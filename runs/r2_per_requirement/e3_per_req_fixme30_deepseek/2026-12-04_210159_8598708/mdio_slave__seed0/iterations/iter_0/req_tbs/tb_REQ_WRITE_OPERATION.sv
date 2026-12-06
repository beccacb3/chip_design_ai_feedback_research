`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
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
        forever #5 mdc = ~mdc;
    end
    
    // Task to send MDIO frame
    task send_mdio_bit(input bit bit_value);
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = bit_value;
        @(posedge mdc);
        #1;
    endtask
    
    // Task to release MDIO
    task release_mdio();
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        #1;
    endtask
    
    // Task to send write frame
    task send_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        // Preamble (32 ones)
        repeat (32) send_mdio_bit(1);
        // Start of frame (01)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // Opcode (01 for write)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(phy_addr[i]);
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(reg_addr_val[i]);
        // Turnaround (2 bits - write: 10)
        send_mdio_bit(1);
        send_mdio_bit(0);
        // Data (16 bits)
        for (int i = 15; i >= 0; i--) send_mdio_bit(data[i]);
        // Release MDIO
        release_mdio();
    endtask
    
    // Task to send write frame with custom turnaround
    task send_write_frame_turnaround(input [4:0] phy_addr, input [4:0] reg_addr_val, 
                                     input [15:0] data, input bit ta1, input bit ta2);
        // Preamble (32 ones)
        repeat (32) send_mdio_bit(1);
        // Start of frame (01)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // Opcode (01 for write)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(phy_addr[i]);
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(reg_addr_val[i]);
        // Turnaround (2 bits)
        send_mdio_bit(ta1);
        send_mdio_bit(ta2);
        // Data (16 bits)
        for (int i = 15; i >= 0; i--) send_mdio_bit(data[i]);
        // Release MDIO
        release_mdio();
    endtask
    
    // Task to check write operation
    task check_write_operation(input [4:0] phy_addr, input [4:0] reg_addr_val, 
                               input [15:0] expected_data, input string test_name);
        // Wait for write signal
        wait (reg_write === 1);
        #1;
        
        // Check reg_addr
        if (reg_addr !== reg_addr_val) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_addr mismatch: expected %0d, got %0d", 
                   test_name, reg_addr_val, reg_addr);
        end
        
        // Check reg_dout
        if (reg_dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_dout mismatch: expected %0h, got %0h", 
                   test_name, expected_data, reg_dout);
        end
        
        // Check reg_read is low
        if (reg_read !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_read should be 0 during write", test_name);
        end
        
        // Check reg_write is high
        if (reg_write !== 1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_write should be 1", test_name);
        end
        
        $display("INFO: [REQ_WRITE_OPERATION] %s passed", test_name);
    endtask
    
    // Task to check no write operation
    task check_no_write(input string test_name);
        // Wait a few cycles
        repeat (5) @(posedge mdc);
        #1;
        
        if (reg_write !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_write should be 0", test_name);
        end
        
        $display("INFO: [REQ_WRITE_OPERATION] %s passed", test_name);
    endtask
    
    // Task to check MDIO driver disabled
    task check_mdio_disabled(input string test_name);
        // Check that MDIO is high impedance
        if (mdio_drive !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - MDIO should be high impedance", test_name);
        end
        
        $display("INFO: [REQ_WRITE_OPERATION] %s passed", test_name);
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00001;
        reg_din = 16'h0000;
        
        // Reset sequence
        @(negedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 1: write_opcode_detected - Basic write operation
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_opcode_detected test");
        send_write_frame(5'b00001, 5'b00010, 16'hABCD);
        check_write_operation(5'b00001, 5'b00010, 16'hABCD, "write_opcode_detected");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 2: write_data_shift - Write with shifting data pattern
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_data_shift test");
        send_write_frame(5'b00001, 5'b00011, 16'h5555);
        check_write_operation(5'b00001, 5'b00011, 16'h5555, "write_data_shift");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 3: write_data_shift_zero - Write with all zeros
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_data_shift_zero test");
        send_write_frame(5'b00001, 5'b00100, 16'h0000);
        check_write_operation(5'b00001, 5'b00100, 16'h0000, "write_data_shift_zero");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 4: write_complete - Write with complete data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete test");
        send_write_frame(5'b00001, 5'b00101, 16'hFFFF);
        check_write_operation(5'b00001, 5'b00101, 16'hFFFF, "write_complete");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 5: write_signal_asserted - Check write signal assertion
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_signal_asserted test");
        send_write_frame(5'b00001, 5'b00110, 16'h1234);
        check_write_operation(5'b00001, 5'b00110, 16'h1234, "write_signal_asserted");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 6: write_turnaround_first_bit - Valid first turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_turnaround_first_bit test");
        send_write_frame_turnaround(5'b00001, 5'b00111, 16'hAAAA, 1, 0);
        check_write_operation(5'b00001, 5'b00111, 16'hAAAA, "write_turnaround_first_bit");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 7: write_turnaround_second_bit - Valid second turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_turnaround_second_bit test");
        send_write_frame_turnaround(5'b00001, 5'b01000, 16'hBBBB, 1, 0);
        check_write_operation(5'b00001, 5'b01000, 16'hBBBB, "write_turnaround_second_bit");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 8: invalid_first_turnaround_bit - Invalid first turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting invalid_first_turnaround_bit test");
        send_write_frame_turnaround(5'b00001, 5'b01001, 16'hCCCC, 0, 0);
        check_no_write("invalid_first_turnaround_bit");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 9: invalid_second_turnaround_bit - Invalid second turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting invalid_second_turnaround_bit test");
        send_write_frame_turnaround(5'b00001, 5'b01010, 16'hDDDD, 1, 1);
        check_no_write("invalid_second_turnaround_bit");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 10: write_complete_zero - Write complete with zero data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete_zero test");
        send_write_frame(5'b00001, 5'b01011, 16'h0000);
        check_write_operation(5'b00001, 5'b01011, 16'h0000, "write_complete_zero");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 11: write_complete_ones - Write complete with ones data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete_ones test");
        send_write_frame(5'b00001, 5'b01100, 16'hFFFF);
        check_write_operation(5'b00001, 5'b01100, 16'hFFFF, "write_complete_ones");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 12: write_complete_mixed - Write complete with mixed data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete_mixed test");
        send_write_frame(5'b00001, 5'b01101, 16'hA5A5);
        check_write_operation(5'b00001, 5'b01101, 16'hA5A5, "write_complete_mixed");
        
        // Reset between tests
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 13: write_driver_disabled - Check MDIO driver disabled after write
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_driver_disabled test");
        send_write_frame(5'b00001, 5'b01110, 16'h5A5A);
        check_write_operation(5'b00001, 5'b01110, 16'h5A5A, "write_driver_disabled");
        check_mdio_disabled("write_driver_disabled");
        
        // Test with non-matching address
        $display("INFO: [REQ_WRITE_OPERATION] Testing non-matching address");
        send_write_frame(5'b00010, 5'b01111, 16'h1234);
        check_no_write("non_matching_address");
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
endmodule
