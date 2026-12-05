`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_value;
    
    // Drive mdio: when mdio_drive is 1, drive value; else high-Z
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // DUT instantiation
    mdio_slave dut (
        .reset(reset),
        .mdc(mdc),
        .mdio(mdio),
        .dev_addr(dev_addr),
        .reg_addr(reg_addr),
        .reg_read(reg_read),
        .reg_write(reg_write),
        .reg_dout(reg_dout),
        .reg_din(reg_din)
    );
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc;
    end
    
    // Task to apply reset
    task automatic apply_reset();
        reset = 1;
        @(negedge mdc);
        @(negedge mdc);
        reset = 0;
        // Wait for DUT to settle after reset deassertion
        @(posedge mdc);
        @(negedge mdc);
    endtask
    
    // Task to check reset state
    task automatic check_reset_state(input string scenario);
        // Check register outputs
        if (reg_addr !== 5'b0) 
            $fatal(1, "FAIL: [REQ_RESET] %s - reg_addr not cleared (got %0d)", scenario, reg_addr);
        if (reg_read !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s - reg_read not deasserted", scenario);
        if (reg_write !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s - reg_write not deasserted", scenario);
        if (reg_dout !== 16'b0)
            $fatal(1, "FAIL: [REQ_RESET] %s - reg_dout not cleared", scenario);
        
        // Release testbench driver and check mdio is high-impedance
        mdio_drive = 0;
        #1; // Small delay to allow bus to settle
        if (mdio !== 1'bz)
            $fatal(1, "FAIL: [REQ_RESET] %s - mdio not high-impedance (got %b)", scenario, mdio);
    endtask
    
    // Task to send MDIO frame (simplified - just preamble + start + op + addr + data)
    task automatic send_mdio_frame(input logic [4:0] phy_addr, input logic [4:0] reg_addr_val, 
                         input logic [15:0] data, input logic is_read);
        // Preamble: 32 ones
        repeat (32) begin
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = 1;
        end
        
        // Start: 01
        @(negedge mdc); mdio_value = 0;
        @(negedge mdc); mdio_value = 1;
        
        // Op code: 01 for write, 10 for read
        if (is_read) begin
            @(negedge mdc); mdio_value = 1;
            @(negedge mdc); mdio_value = 0;
        end else begin
            @(negedge mdc); mdio_value = 0;
            @(negedge mdc); mdio_value = 1;
        end
        
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_value = phy_addr[i];
        end
        
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_value = reg_addr_val[i];
        end
        
        // Turnaround (2 bits) - for write: 10, for read: Z0
        if (is_read) begin
            @(negedge mdc); mdio_drive = 0; // Z
            @(negedge mdc); mdio_drive = 1; mdio_value = 0;
        end else begin
            @(negedge mdc); mdio_value = 1;
            @(negedge mdc); mdio_value = 0;
        end
        
        // Data (16 bits)
        for (int i = 15; i >= 0; i--) begin
            @(negedge mdc);
            if (is_read) begin
                mdio_drive = 0; // Let slave drive
            end else begin
                mdio_value = data[i];
            end
        end
        
        // End of frame
        @(negedge mdc);
        mdio_drive = 0;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00001;
        reg_din = 16'hABCD;
        
        // Wait for initial clock
        @(negedge mdc);
        
        // Scenario 1: reset_active - basic reset check
        begin
            // First, put some activity on the bus
            mdio_drive = 1;
            mdio_value = 1;
            repeat (10) @(negedge mdc);
            
            // Apply reset
            apply_reset();
            
            // Check state
            check_reset_state("reset_active");
            
            // Verify module doesn't respond to frames after reset
            // Send a write frame with matching address
            send_mdio_frame(5'b00001, 5'b00010, 16'h1234, 0);
            
            // After frame, check that no write was registered
            if (reg_write !== 0)
                $fatal(1, "FAIL: [REQ_RESET] reset_active - module responded to frame after reset");
            if (reg_addr !== 5'b0)
                $fatal(1, "FAIL: [REQ_RESET] reset_active - reg_addr changed after reset");
        end
        
        // Scenario 2: reset_active_mdio_high
        begin
            // Drive mdio high
            mdio_drive = 1;
            mdio_value = 1;
            repeat (5) @(negedge mdc);
            
            // Apply reset while mdio is high
            apply_reset();
            
            // Check state
            check_reset_state("reset_active_mdio_high");
            
            // Verify module doesn't respond
            send_mdio_frame(5'b00001, 5'b00011, 16'h5678, 0);
            if (reg_write !== 0)
                $fatal(1, "FAIL: [REQ_RESET] reset_active_mdio_high - module responded to frame after reset");
        end
        
        // Scenario 3: reset_active_mdio_low
        begin
            // Drive mdio low
            mdio_drive = 1;
            mdio_value = 0;
            repeat (5) @(negedge mdc);
            
            // Apply reset while mdio is low
            apply_reset();
            
            // Check state
            check_reset_state("reset_active_mdio_low");
            
            // Verify module doesn't respond
            send_mdio_frame(5'b00001, 5'b00100, 16'h9ABC, 0);
            if (reg_write !== 0)
                $fatal(1, "FAIL: [REQ_RESET] reset_active_mdio_low - module responded to frame after reset");
        end
        
        // Additional check: after reset, read operation should also be ignored
        begin
            // Apply reset
            apply_reset();
            
            // Try read operation
            send_mdio_frame(5'b00001, 5'b00101, 16'h0000, 1);
            
            // Check no read was registered
            if (reg_read !== 0)
                $fatal(1, "FAIL: [REQ_RESET] - module responded to read after reset");
        end
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Monitor for unexpected activity
    always @(posedge reg_read or posedge reg_write) begin
        if (!reset)
            $fatal(1, "FAIL: [REQ_RESET] - unexpected read/write signal after reset");
    end
    
endmodule
