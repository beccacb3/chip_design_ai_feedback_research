`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire reg_read;
    wire reg_write;
    wire [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_value;
    
    // Drive mdio: high-Z when not driving, otherwise drive value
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
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        begin
            // Check register outputs
            if (reg_addr !== 5'b0)
                $fatal(1, "FAIL: [REQ_RESET] %s - reg_addr not cleared, got %0d", scenario, reg_addr);
            if (reg_read !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s - reg_read not deasserted", scenario);
            if (reg_write !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s - reg_write not deasserted", scenario);
            if (reg_dout !== 16'b0)
                $fatal(1, "FAIL: [REQ_RESET] %s - reg_dout not cleared", scenario);
            
            // Check MDIO is high-impedance (not driven by DUT)
            // Release testbench drive first to observe DUT output
            mdio_drive = 0;
            #1; // Allow DUT output to settle
            if (mdio !== 1'bz)
                $fatal(1, "FAIL: [REQ_RESET] %s - MDIO not high-impedance", scenario);
        end
    endtask
    
    // Task to apply reset and check
    task apply_reset_and_check(input string scenario);
        begin
            // Apply reset
            @(negedge mdc);
            reset = 1;
            @(posedge mdc);
            #1;
            check_reset_state(scenario);
            
            // Hold reset for a few cycles
            repeat (3) @(posedge mdc);
            #1;
            check_reset_state(scenario);
            
            // Release reset
            @(negedge mdc);
            reset = 0;
            @(posedge mdc);
            #1;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        reset = 0;
        dev_addr = 5'b0;
        reg_din = 16'b0;
        mdio_drive = 0;
        mdio_value = 0;
        
        // Wait for initial stabilization
        #20;
        
        // Scenario 1: reset_active - basic reset with MDIO idle
        $display("Starting scenario: reset_active");
        mdio_drive = 0;  // MDIO high-Z
        apply_reset_and_check("reset_active");
        
        // Scenario 2: reset_active_mdio_high - reset with MDIO driven high
        $display("Starting scenario: reset_active_mdio_high");
        mdio_drive = 1;
        mdio_value = 1;
        #10;
        apply_reset_and_check("reset_active_mdio_high");
        
        // Scenario 3: reset_active_mdio_low - reset with MDIO driven low
        $display("Starting scenario: reset_active_mdio_low");
        mdio_drive = 1;
        mdio_value = 0;
        #10;
        apply_reset_and_check("reset_active_mdio_low");
        
        // Additional check: reset during active operation
        // Simulate some activity before reset
        $display("Starting scenario: reset_during_activity");
        mdio_drive = 1;
        mdio_value = 1;
        #10;
        
        // Send some preamble bits
        repeat (10) begin
            @(negedge mdc);
            mdio_value = 1;
        end
        
        // Apply reset during activity
        @(negedge mdc);
        reset = 1;
        mdio_drive = 0;  // Release MDIO before checking
        @(posedge mdc);
        #1;
        check_reset_state("reset_during_activity");
        
        // Hold reset
        repeat (3) @(posedge mdc);
        #1;
        check_reset_state("reset_during_activity");
        
        // Release reset
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        #1;
        
        // Final check after reset release
        check_reset_state("post_reset_release");
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Watchdog timeout
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end

endmodule
