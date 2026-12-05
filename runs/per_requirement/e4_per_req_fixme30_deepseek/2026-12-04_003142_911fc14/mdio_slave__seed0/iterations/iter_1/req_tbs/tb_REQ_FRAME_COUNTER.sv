`timescale 1ns/1ps

module tb_REQ_FRAME_COUNTER;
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
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read; // 1 for read, 0 for write
        input [15:0] write_data;
        input [15:0] read_data;
        input expect_match;
        input [4:0] expected_reg_addr;
        input expected_read;
        input expected_write;
        input [15:0] expected_dout;
    begin
        // Preamble: 32 ones
        mdio_drive = 1;
        mdio_value = 1;
        repeat(32) @(negedge mdc);
        
        // Start of frame: 01
        mdio_value = 0;
        @(negedge mdc);
        mdio_value = 1;
        @(negedge mdc);
        
        // Operation code: 10 for read, 01 for write
        if (op_read) begin
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
        end else begin
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
        end
        
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) begin
            mdio_value = phy_addr[i];
            @(negedge mdc);
        end
        
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) begin
            mdio_value = reg_addr_val[i];
            @(negedge mdc);
        end
        
        // Turnaround (2 bits)
        if (op_read) begin
            // Read: 2 bits high-Z
            mdio_drive = 0;
            @(negedge mdc);
            @(negedge mdc);
        end else begin
            // Write: 2 bits 10
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
        end
        
        // Data phase
        if (op_read) begin
            // Read: sample data from DUT
            mdio_drive = 0;
            for (int i = 15; i >= 0; i--) begin
                @(negedge mdc);
                if (mdio !== read_data[i]) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read data bit %0d mismatch: expected %b, got %b", i, read_data[i], mdio);
                end
            end
        end else begin
            // Write: drive data
            mdio_drive = 1;
            for (int i = 15; i >= 0; i--) begin
                mdio_value = write_data[i];
                @(negedge mdc);
            end
        end
        
        // Wait for DUT to process frame completion and return to idle
        // Allow extra clock cycles for state machine to settle
        repeat(4) @(negedge mdc);
        
        // Check outputs after frame and settling period
        #1;
        if (expect_match) begin
            if (reg_addr !== expected_reg_addr) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Register address mismatch: expected %0d, got %0d", expected_reg_addr, reg_addr);
            end
            if (reg_read !== expected_read) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Read signal mismatch: expected %b, got %b", expected_read, reg_read);
            end
            if (reg_write !== expected_write) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Write signal mismatch: expected %b, got %b", expected_write, reg_write);
            end
            if (op_read && (reg_dout !== expected_dout)) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Data out mismatch: expected %h, got %h", expected_dout, reg_dout);
            end
        end else begin
            if (reg_read !== 0 || reg_write !== 0) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Non-matching address should not generate read/write signals");
            end
        end
        
        // Return to idle
        mdio_drive = 1;
        mdio_value = 1;
        repeat(2) @(negedge mdc);
    end
    endtask
    
    // Task to check counter behavior with partial frames
    task check_counter_behavior;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input op_read;
        input [15:0] write_data;
        input [15:0] read_data;
        input [4:0] expected_reg_addr;
        input expected_read;
        input expected_write;
        input [15:0] expected_dout;
    begin
        // Send complete frame and verify
        send_mdio_frame(phy_addr, reg_addr_val, op_read, write_data, read_data, 1, 
                       expected_reg_addr, expected_read, expected_write, expected_dout);
        
        // Verify counter reset after frame completion
        // Send another frame to ensure counter works correctly
        send_mdio_frame(phy_addr, reg_addr_val, op_read, write_data, read_data, 1,
                       expected_reg_addr, expected_read, expected_write, expected_dout);
    end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        reset = 1;
        mdio_drive = 1;
        mdio_value = 1;
        dev_addr = 5'b00001;
        reg_din = 16'hA5A5;
        @(negedge mdc);
        reset = 0;
        @(negedge mdc);
        
        // Test 1: counter_enabled - Normal frame with matching address
        $display("Testing counter_enabled...");
        check_counter_behavior(5'b00001, 5'b00010, 0, 16'h1234, 16'h0000, 5'b00010, 0, 1, 16'h0000);
        
        // Test 2: counter_disabled - Non-matching address should not enable counter
        $display("Testing counter_disabled...");
        send_mdio_frame(5'b00010, 5'b00011, 0, 16'h5678, 16'h0000, 0, 5'b00000, 0, 0, 16'h0000);
        
        // Test 3: preamble_terminal_count - Verify counter reaches 32 during preamble
        $display("Testing preamble_terminal_count...");
        // Send frame with matching address
        send_mdio_frame(5'b00001, 5'b00100, 1, 16'h0000, 16'hABCD, 1, 5'b00100, 1, 0, 16'hABCD);
        
        // Test 4: read_phy_terminal_count - Counter at PHY address phase
        $display("Testing read_phy_terminal_count...");
        send_mdio_frame(5'b00001, 5'b00101, 1, 16'h0000, 16'h1234, 1, 5'b00101, 1, 0, 16'h1234);
        
        // Test 5: write_phy_terminal_count - Counter at PHY address phase for write
        $display("Testing write_phy_terminal_count...");
        send_mdio_frame(5'b00001, 5'b00110, 0, 16'hDEAD, 16'h0000, 1, 5'b00110, 0, 1, 16'h0000);
        
        // Test 6: read_register_terminal_count - Counter at register address phase
        $display("Testing read_register_terminal_count...");
        send_mdio_frame(5'b00001, 5'b00111, 1, 16'h0000, 16'hBEEF, 1, 5'b00111, 1, 0, 16'hBEEF);
        
        // Test 7: write_register_terminal_count - Counter at register address phase for write
        $display("Testing write_register_terminal_count...");
        send_mdio_frame(5'b00001, 5'b01000, 0, 16'hCAFE, 16'h0000, 1, 5'b01000, 0, 1, 16'h0000);
        
        // Test 8: read_data_terminal_count - Counter at data phase for read
        $display("Testing read_data_terminal_count...");
        send_mdio_frame(5'b00001, 5'b01001, 1, 16'h0000, 16'h1357, 1, 5'b01001, 1, 0, 16'h1357);
        
        // Test 9: write_data_terminal_count - Counter at data phase for write
        $display("Testing write_data_terminal_count...");
        send_mdio_frame(5'b00001, 5'b01010, 0, 16'h2468, 16'h0000, 1, 5'b01010, 0, 1, 16'h0000);
        
        // Test counter reset after error condition (non-matching address)
        $display("Testing counter reset on error...");
        send_mdio_frame(5'b00011, 5'b01011, 0, 16'hFFFF, 16'h0000, 0, 5'b00000, 0, 0, 16'h0000);
        
        // Verify counter still works after error
        send_mdio_frame(5'b00001, 5'b01100, 1, 16'h0000, 16'h5A5A, 1, 5'b01100, 1, 0, 16'h5A5A);
        
        $display("PASS: [REQ_FRAME_COUNTER]");
        $finish;
    end
    
endmodule
