`timescale 1ns/1ps

module tb_REQ_FEEDBACK_COMPUTATION;
    // DUT signals
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;
    
    // Testbench control
    integer test_count;
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Clock generation
    initial begin
        CLK = 0;
        forever #5 CLK = ~CLK;
    end
    
    // Task to apply one clock cycle with given inputs
    task apply_input;
        input bitval_in;
        input enable_in;
        input rst_in;
        begin
            @(negedge CLK);
            BITVAL = bitval_in;
            Enable = enable_in;
            RST = rst_in;
            @(posedge CLK);
            #1; // Sample after clock edge
        end
    endtask
    
    // Task to check feedback behavior
    // Sets up specific CRC[6] state and BITVAL, then checks inv effect
    task check_feedback;
        input [6:0] initial_crc;
        input bitval_in;
        input [6:0] expected_crc;
        input string scenario_name;
        reg [6:0] current_crc;
        reg [6:0] expected_crc_calc;
        reg inv_calc;
        begin
            // Reset to known state
            apply_input(0, 0, 1);
            
            // Set CRC[6] to desired value
            // After reset, CRC=0, so CRC[6]=0
            // To set CRC[6]=1, apply BITVAL=1 with Enable=1
            // After that, CRC becomes 7'b1001000 (as computed from spec)
            if (initial_crc[6] == 1) begin
                apply_input(1, 1, 0);
                current_crc = 7'b1001000;
            end else begin
                current_crc = 7'b0000000;
            end
            
            // Compute expected CRC based on current state and input bit
            // Correct shift-right operation: CRC_next = {inv, CRC[6:1]} ^ (inv ? 7'b0001000 : 0)
            // But spec says shift right, so CRC_next = {CRC[5:0], inv} ^ (inv ? 7'b0001000 : 0)
            inv_calc = bitval_in ^ current_crc[6];
            expected_crc_calc = {current_crc[5:0], inv_calc} ^ (inv_calc ? 7'b0001000 : 7'b0000000);
            
            // Apply the test bit
            @(negedge CLK);
            BITVAL = bitval_in;
            Enable = 1;
            RST = 0;
            @(posedge CLK);
            #1;
            
            // Check the result
            if (CRC !== expected_crc_calc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: expected CRC=%07b, got %07b", scenario_name, expected_crc_calc, CRC);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    initial begin
        // Initialize
        test_count = 0;
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        #10;
        
        // Test scenario: feedback_when_msb_zero_bitval_zero
        // CRC[6]=0, BITVAL=0 => inv=0
        // CRC_next = {0,0,0,0,0,0,0} ^ 0 = 0000000
        check_feedback(7'b0000000, 0, 7'b0000000, "feedback_when_msb_zero_bitval_zero");
        
        // Test scenario: feedback_when_msb_zero_bitval_one
        // CRC[6]=0, BITVAL=1 => inv=1
        // CRC_next = {0,0,0,0,0,0,1} ^ 0001000 = 0001001
        check_feedback(7'b0000000, 1, 7'b0001001, "feedback_when_msb_zero_bitval_one");
        
        // Test scenario: feedback_when_msb_one_bitval_zero
        // CRC[6]=1, BITVAL=0 => inv=1
        // current_crc = 1001000, CRC_next = {0,0,1,0,0,0,1} ^ 0001000 = 0010001
        check_feedback(7'b1000000, 0, 7'b0010001, "feedback_when_msb_one_bitval_zero");
        
        // Test scenario: feedback_when_msb_one_bitval_one
        // CRC[6]=1, BITVAL=1 => inv=0
        // current_crc = 1001000, CRC_next = {0,0,1,0,0,0,0} ^ 0 = 0010000
        check_feedback(7'b1000000, 1, 7'b0010000, "feedback_when_msb_one_bitval_one");
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end
    
endmodule
