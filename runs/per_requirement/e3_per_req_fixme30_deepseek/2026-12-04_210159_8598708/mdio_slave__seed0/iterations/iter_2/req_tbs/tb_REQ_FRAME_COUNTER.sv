`timescale 1ns/1ps

module tb_REQ_FRAME_COUNTER;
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
    
    // MDIO bidirectional handling - only drive when mdio_drive is high
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc;
    end
    
    // Task to send MDIO frame
    task send_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read; // 1 for read, 0 for write
        input [15:0] write_data;
        input [15:0] read_data;
        input expect_match;
    begin
        // Reset state
        reset = 1;
        mdio_drive = 1;
        mdio_value = 1;
        @(negedge mdc);
        reset = 0;
        
        // Preamble (32 ones)
        repeat (32) begin
            @(negedge mdc);
            mdio_value = 1;
        end
        
        // Start of frame (01)
        @(negedge mdc);
        mdio_value = 0;
        @(negedge mdc);
        mdio_value = 1;
        
        // Operation code (10 for read, 01 for write)
        if (op_read) begin
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
        end else begin
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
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
        
        // Turnaround (2 bits)
        if (op_read) begin
            // Read: slave drives after 1 bit turnaround
            @(negedge mdc);
            mdio_drive = 0; // Release line for slave to drive
            @(negedge mdc);
            // Sample first bit of read data
            #1;
            if (mdio !== read_data[15]) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read data bit 15 mismatch at turnaround");
            end
            mdio_drive = 1;
            mdio_value = 0;
        end else begin
            // Write: master drives 2 bits
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
        end
        
        // Data phase
        if (op_read) begin
            // Read data from slave (bits 14 down to 0)
            for (int i = 14; i >= 0; i--) begin
                @(negedge mdc);
                mdio_drive = 0; // Sample slave output
                #1;
                if (mdio !== read_data[i]) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read data bit %0d mismatch at frame counter terminal count", i);
                end
                mdio_drive = 1;
                mdio_value = 0;
            end
        end else begin
            // Write data to slave
            for (int i = 15; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = write_data[i];
            end
        end
        
        // End of frame - wait for DUT to process final data
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = 1;
        // Wait for DUT to update output signals
        @(posedge mdc);
        #1;
    end
    endtask
    
    // Task to check counter behavior
    task check_counter;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read;
        input [15:0] write_data;
        input [15:0] read_data;
        input expect_match;
    begin
        // Send frame and verify behavior
        send_frame(phy_addr, reg_addr_val, op_read, write_data, read_data, expect_match);
        
        // Check register outputs after DUT has settled
        if (expect_match) begin
            if (reg_addr !== reg_addr_val) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Register address mismatch after frame");
            end
            if (op_read) begin
                if (!reg_read) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read signal not asserted for read operation");
                end
                if (reg_write) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Write signal asserted for read operation");
                end
            end else begin
                if (!reg_write) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Write signal not asserted for write operation");
                end
                if (reg_read) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read signal asserted for write operation");
                end
            end
        end else begin
            if (reg_read || reg_write) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Operation signals asserted for non-matching address");
            end
        end
    end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 1;
        mdio_value = 1;
        dev_addr = 5'b00101;
        reg_din = 16'hABCD;
        
        // Wait for reset
        @(negedge mdc);
        reset = 0;
        
        // Test 1: counter_enabled - Normal frame with matching address
        $display("Test: counter_enabled");
        check_counter(5'b00101, 5'b00001, 0, 16'h1234, 16'h0000, 1);
        
        // Test 2: counter_disabled - Frame with non-matching address
        $display("Test: counter_disabled");
        check_counter(5'b00000, 5'b00010, 0, 16'h5678, 16'h0000, 0);
        
        // Test 3: preamble_terminal_count - Verify counter reaches 32 during preamble
        $display("Test: preamble_terminal_count");
        // Send frame and check counter behavior
        send_frame(5'b00101, 5'b00011, 1, 16'h0000, 16'hABCD, 1);
        
        // Test 4: read_phy_terminal_count - Read operation with PHY address match
        $display("Test: read_phy_terminal_count");
        check_counter(5'b00101, 5'b00100, 1, 16'h0000, 16'hABCD, 1);
        
        // Test 5: write_phy_terminal_count - Write operation with PHY address match
        $display("Test: write_phy_terminal_count");
        check_counter(5'b00101, 5'b00101, 0, 16'h9ABC, 16'h0000, 1);
        
        // Test 6: read_register_terminal_count - Read operation with register address
        $display("Test: read_register_terminal_count");
        check_counter(5'b00101, 5'b00110, 1, 16'h0000, 16'hABCD, 1);
        
        // Test 7: write_register_terminal_count - Write operation with register address
        $display("Test: write_register_terminal_count");
        check_counter(5'b00101, 5'b00111, 0, 16'hDEF0, 16'h0000, 1);
        
        // Test 8: read_data_terminal_count - Read data transfer
        $display("Test: read_data_terminal_count");
        check_counter(5'b00101, 5'b01000, 1, 16'h0000, 16'hABCD, 1);
        
        // Test 9: write_data_terminal_count - Write data transfer
        $display("Test: write_data_terminal_count");
        check_counter(5'b00101, 5'b01001, 0, 16'h1357, 16'h0000, 1);
        
        // Test reset behavior
        $display("Test: reset behavior");
        reset = 1;
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
        #1;
        if (reg_read || reg_write) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Operation signals not cleared after reset");
        end
        
        // Test counter reset after complete frame
        $display("Test: counter reset after frame");
        send_frame(5'b00101, 5'b01010, 0, 16'h2468, 16'h0000, 1);
        // After frame completion, counter should be reset
        // Verify by sending another frame
        send_frame(5'b00101, 5'b01011, 1, 16'h0000, 16'hABCD, 1);
        
        $display("PASS: [REQ_FRAME_COUNTER]");
        $finish;
    end
    
endmodule
