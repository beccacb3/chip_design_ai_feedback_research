`timescale 1ns/1ps

module tb_REQ_ADDRESS_MISMATCH_IGNORE;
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
    
    // MDIO bidirectional handling
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #50 mdc = ~mdc; // 10MHz clock
    end
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read; // 1 for read, 0 for write
        input [15:0] write_data;
        input drive_data; // 1 to drive data phase, 0 to leave Z
    begin
        integer i;
        // Preamble (32 ones)
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            mdio_drive = 1;
            mdio_value = 1;
        end
        
        // Start of frame (01)
        @(negedge mdc);
        mdio_value = 0;
        @(negedge mdc);
        mdio_value = 1;
        
        // Operation code (10 for read, 01 for write)
        @(negedge mdc);
        mdio_value = op_read ? 1 : 0;
        @(negedge mdc);
        mdio_value = op_read ? 0 : 1;
        
        // PHY address (5 bits)
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_value = phy_addr[i];
        end
        
        // Register address (5 bits)
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_value = reg_addr_val[i];
        end
        
        // Turnaround (2 bits)
        if (op_read) begin
            // Read: first bit Z, second bit slave drives
            @(negedge mdc);
            mdio_drive = 0; // Release line
            @(negedge mdc);
            // Slave should drive now, but we're testing mismatch so it shouldn't
        end else begin
            // Write: both bits driven by master
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 1;
        end
        
        // Data phase
        if (drive_data) begin
            if (op_read) begin
                // Read: slave drives, we just sample
                mdio_drive = 0;
            end else begin
                // Write: master drives data
                mdio_drive = 1;
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_value = write_data[i];
                end
            end
        end else begin
            // Don't drive data phase
            mdio_drive = 0;
        end
        
        // End of frame
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        #10;
    end
    endtask
    
    // Task to check idle state
    task check_idle_state;
        input string scenario;
    begin
        if (reg_read !== 0) 
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_read asserted after address mismatch", scenario);
        if (reg_write !== 0) 
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_write asserted after address mismatch", scenario);
        if (reg_addr !== 0) 
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_addr not zero after address mismatch", scenario);
        if (reg_dout !== 0) 
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] %s: reg_dout not zero after address mismatch", scenario);
    end
    endtask
    
    // Test 1: PHY address mismatch during read operation
    task test_phy_addr_mismatch_read;
    begin
        // Reset DUT
        reset = 1;
        mdio_drive = 0;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Set device address
        dev_addr = 5'b00101;
        
        // Send frame with mismatched PHY address (5'b01010) and read operation
        send_mdio_frame(5'b01010, 5'b00011, 1, 16'h0000, 0);
        
        // Wait for state machine to settle
        repeat (5) @(negedge mdc);
        
        // Check that module ignored the frame
        check_idle_state("read_mismatch");
        
        // Verify no data was captured
        if (reg_dout !== 16'h0000)
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] read_mismatch: reg_dout changed");
    end
    endtask
    
    // Test 2: PHY address mismatch during write operation
    task test_phy_addr_mismatch_write;
    begin
        // Reset DUT
        reset = 1;
        mdio_drive = 0;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Set device address
        dev_addr = 5'b00101;
        
        // Send frame with mismatched PHY address (5'b01010) and write operation
        send_mdio_frame(5'b01010, 5'b00100, 0, 16'hABCD, 1);
        
        // Wait for state machine to settle
        repeat (5) @(negedge mdc);
        
        // Check that module ignored the frame
        check_idle_state("write_mismatch");
        
        // Verify no data was captured
        if (reg_dout !== 16'h0000)
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] write_mismatch: reg_dout changed");
    end
    endtask
    
    // Test 3: Verify module still works with matching address (sanity check)
    task test_matching_address;
    begin
        logic [15:0] read_data;
        integer i;
        
        // Reset DUT
        reset = 1;
        mdio_drive = 0;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Set device address
        dev_addr = 5'b00101;
        
        // First, do a write with matching address
        send_mdio_frame(5'b00101, 5'b00010, 0, 16'h1234, 1);
        
        // Wait for write to complete
        repeat (5) @(negedge mdc);
        
        // Check write was performed
        if (reg_write !== 1)
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_write: reg_write not asserted");
        if (reg_addr !== 5'b00010)
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_write: reg_addr mismatch");
        
        // Now do a read with matching address
        reg_din = 16'h5678;
        send_mdio_frame(5'b00101, 5'b00010, 1, 16'h0000, 0);
        
        // Wait for read to complete
        repeat (5) @(negedge mdc);
        
        // Check read was performed
        if (reg_read !== 1)
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_read: reg_read not asserted");
        if (reg_addr !== 5'b00010)
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] sanity_read: reg_addr mismatch");
    end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Wait for reset
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Run tests
        test_phy_addr_mismatch_read();
        test_phy_addr_mismatch_write();
        test_matching_address();
        
        // All tests passed
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Simulation timeout");
    end

endmodule
