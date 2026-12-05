`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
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

    // Task to apply reset and check all internal state cleared
    task apply_reset_and_check(input string scenario);
        // Apply reset
        @(negedge mdc);
        reset = 1;
        @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        @(negedge mdc);

        // Release testbench drive on mdio before checking DUT output
        mdio_drive = 0;
        #1; // Allow bus to settle

        // Check outputs after reset
        if (reg_addr !== 5'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_addr not cleared (got %0d)", scenario, reg_addr); end
        if (reg_read !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_read not deasserted", scenario); end
        if (reg_write !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_write not deasserted", scenario); end
        if (reg_dout !== 16'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: reg_dout not cleared (got %0h)", scenario, reg_dout); end
        // Check mdio is high-impedance (DUT not driving)
        if (mdio !== 1'bz)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: mdio not high-impedance after reset", scenario); end
    endtask

    // Task to set up a partial MDIO frame before reset
    task setup_partial_frame();
        // Drive some bits to set internal state
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = 1; // preamble bit
        repeat (32) begin
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send start bits and opcode (write)
        mdio_value = 0; // start bit 0
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 1; // start bit 1
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 0; // opcode bit 0 (write)
        @(posedge mdc);
        @(negedge mdc);
        mdio_value = 1; // opcode bit 1 (write)
        @(posedge mdc);
        @(negedge mdc);
        // Send PHY address (matching dev_addr)
        dev_addr = 5'b10101;
        for (int i = 4; i >= 0; i--) begin
            mdio_value = dev_addr[i];
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send register address
        for (int i = 4; i >= 0; i--) begin
            mdio_value = 1'b0;
            @(posedge mdc);
            @(negedge mdc);
        end
        // Send some data bits
        for (int i = 15; i >= 0; i--) begin
            mdio_value = 1'b1;
            @(posedge mdc);
            @(negedge mdc);
        end
        mdio_drive = 0;
    endtask

    // Scenario 1: reset_active - reset with no prior activity
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b0;
        reg_din = 16'h0;

        // Wait for clock
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset and check
        apply_reset_and_check("reset_active");

        // Scenario 2: reset_active_mdio_high - reset while mdio is driven high
        // Drive mdio high
        mdio_drive = 1;
        mdio_value = 1;
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset
        apply_reset_and_check("reset_active_mdio_high");

        // Scenario 3: reset_active_mdio_low - reset while mdio is driven low
        // Drive mdio low
        mdio_value = 0;
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset
        apply_reset_and_check("reset_active_mdio_low");

        // Scenario 4: reset during active frame (partial frame)
        // Set up a partial frame to put DUT in non-idle state
        setup_partial_frame();
        @(posedge mdc);
        @(negedge mdc);

        // Apply reset during active frame
        apply_reset_and_check("reset_active_during_frame");

        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PHY_ADDRESS_CAPTURE =====
module tb_REQ_PHY_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;  // Changed from logic to wire for inout port
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_out;
    
    // Bidirectional control - continuous assignment on wire
    assign mdio = mdio_drive ? mdio_out : 1'bz;
    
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
    
    // Task to send MDIO frame
    task send_mdio_frame(
        input logic [4:0] phy_addr,
        input logic [4:0] reg_addr_val,
        input logic [1:0] op,
        input logic [15:0] data,
        input logic drive_data
    );
        begin
            // Preamble (32 ones)
            mdio_drive = 1;
            mdio_out = 1;
            repeat (32) @(negedge mdc);
            
            // Start of frame (01)
            mdio_out = 0;
            @(negedge mdc);
            mdio_out = 1;
            @(negedge mdc);
            
            // Operation code (2 bits)
            mdio_out = op[1];
            @(negedge mdc);
            mdio_out = op[0];
            @(negedge mdc);
            
            // PHY address (5 bits)
            for (int i = 4; i >= 0; i--) begin
                mdio_out = phy_addr[i];
                @(negedge mdc);
            end
            
            // Register address (5 bits)
            for (int i = 4; i >= 0; i--) begin
                mdio_out = reg_addr_val[i];
                @(negedge mdc);
            end
            
            // Turnaround (2 bits)
            if (op == 2'b10) begin // Read
                mdio_drive = 0;
                @(negedge mdc);
                @(negedge mdc);
            end else begin // Write
                mdio_out = 1;
                @(negedge mdc);
                mdio_out = 0;
                @(negedge mdc);
            end
            
            // Data (16 bits)
            if (op == 2'b01) begin // Write
                mdio_drive = 1;
                for (int i = 15; i >= 0; i--) begin
                    mdio_out = data[i];
                    @(negedge mdc);
                end
            end else begin // Read
                mdio_drive = 0;
                repeat (16) @(negedge mdc);
            end
            
            // End of frame
            mdio_drive = 1;
            mdio_out = 1;
            @(negedge mdc);
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset = 1;
            mdio_drive = 1;
            mdio_out = 1;
            dev_addr = 5'b00000;
            reg_din = 16'h0000;
            repeat (2) @(negedge mdc);
            reset = 0;
            @(negedge mdc);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        
        // Test 1: phy_addr_shift - Verify PHY address shifting
        reset_dut();
        dev_addr = 5'b10101;
        send_mdio_frame(5'b10101, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b10101) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift - PHY address not captured correctly. Expected 10101, got %05b", dut.phy_add); end
        end
        
        // Test 2: phy_addr_shift_zero - Verify zero PHY address
        reset_dut();
        dev_addr = 5'b00000;
        send_mdio_frame(5'b00000, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b00000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero - PHY address not zero. Got %05b", dut.phy_add); end
        end
        
        // Test 3: phy_addr_capture_start - Verify capture starts correctly
        reset_dut();
        dev_addr = 5'b01010;
        send_mdio_frame(5'b01010, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b01010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start - PHY address capture failed. Got %05b", dut.phy_add); end
        end
        
        // Test 4: read_address_mismatch - Read with mismatched address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00010, 5'b00000, 2'b10, 16'h0000, 0);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch - phy_add_ok should be 0 for mismatched address"); end
        end
        
        // Test 5: read_address_match - Read with matching address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00001, 5'b00000, 2'b10, 16'h0000, 0);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match - phy_add_ok should be 1 for matching address"); end
        end
        
        // Test 6: write_address_mismatch - Write with mismatched address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00010, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch - phy_add_ok should be 0 for mismatched address"); end
        end
        
        // Test 7: write_address_match - Write with matching address
        reset_dut();
        dev_addr = 5'b00001;
        send_mdio_frame(5'b00001, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add_ok !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match - phy_add_ok should be 1 for matching address"); end
        end
        
        // Test 8: write_phy_capture_start - Verify write PHY capture
        reset_dut();
        dev_addr = 5'b11111;
        send_mdio_frame(5'b11111, 5'b00000, 2'b01, 16'h0000, 1);
        @(posedge mdc);
        #1;
        if (dut.phy_add !== 5'b11111) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start - PHY address not captured for write. Got %05b", dut.phy_add); end
        end
        
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_PHY_ADDRESS_CAPTURE u_REQ_PHY_ADDRESS_CAPTURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_PHY_ADDRESS_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
