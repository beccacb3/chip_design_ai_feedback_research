`timescale 1ns/1ps

module tb_UART_RXSM;

// DUT interface signals
reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
reg [1:0] Par;
wire [8:0] RD;
wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

// Testbench control
integer test_count = 0;
reg [7:0] tx_data;
reg tx_parity;
reg [1:0] tx_stop_bits;
reg [1:0] tx_parity_type;
reg tx_parity_en;
reg tx_len;
reg tx_num_stop;

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// DUT instantiation
UART_RXSM dut (
    .Rst(Rst),
    .Clk(Clk),
    .CE_16x(CE_16x),
    .Len(Len),
    .NumStop(NumStop),
    .ParEn(ParEn),
    .Par(Par),
    .RxD(RxD),
    .RD(RD),
    .WE_RHR(WE_RHR),
    .RxWait(RxWait),
    .RxIdle(RxIdle),
    .RxStart(RxStart),
    .RxShift(RxShift),
    .RxParity(RxParity),
    .RxStop(RxStop),
    .RxError(RxError)
);

// Task to apply reset
task apply_reset;
begin
    Rst = 1;
    CE_16x = 0;
    RxD = 1;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    @(posedge Clk);
    #1;
    Rst = 0;
    CE_16x = 1;
    @(posedge Clk);
    #1;
end
endtask

// Task to wait for a specific state with timeout
task wait_for_state;
    input [7:0] expected_state;
    input integer timeout_cycles;
    integer i;
    reg [7:0] current_state;
    reg found;
begin
    found = 0;
    current_state = {RxError, RxStop, RxParity, RxShift, RxStart, RxIdle, RxWait, 1'b0};
    for (i = 0; i < timeout_cycles; i = i + 1) begin
        @(posedge Clk);
        #1;
        current_state = {RxError, RxStop, RxParity, RxShift, RxStart, RxIdle, RxWait, 1'b0};
        if (current_state[7:1] == expected_state[7:1]) begin
            found = 1;
            i = timeout_cycles; // exit loop
        end
    end
    if (!found) begin
        $fatal(1, "FAIL: Timeout waiting for state %h, current state %h", expected_state, current_state);
    end
end
endtask

// Task to send a UART frame
task send_frame;
    input [7:0] data;
    input len_bit;
    input num_stop;
    input par_en;
    input [1:0] par_type;
    integer i;
    reg parity_bit;
    reg [7:0] data_bits;
begin
    // Configure DUT
    Len = len_bit;
    NumStop = num_stop;
    ParEn = par_en;
    Par = par_type;
    
    // Wait for idle
    @(posedge Clk);
    #1;
    
    // Send start bit
    RxD = 0;
    repeat(16) @(posedge Clk);
    #1;
    
    // Send data bits (LSB first)
    data_bits = data;
    for (i = 0; i < (len_bit ? 8 : 7); i = i + 1) begin
        RxD = data_bits[i];
        repeat(16) @(posedge Clk);
        #1;
    end
    
    // Send parity bit if enabled
    if (par_en) begin
        // Calculate parity
        parity_bit = ^data_bits[6:0]; // XOR of data bits
        if (par_type == 2'b00) // Odd parity
            parity_bit = ~parity_bit;
        else if (par_type == 2'b01) // Even parity
            parity_bit = parity_bit;
        else if (par_type == 2'b10) // Stick 0
            parity_bit = 0;
        else // Stick 1
            parity_bit = 1;
        
        RxD = parity_bit;
        repeat(16) @(posedge Clk);
        #1;
    end
    
    // Send stop bits
    for (i = 0; i < (num_stop ? 2 : 1); i = i + 1) begin
        RxD = 1;
        repeat(16) @(posedge Clk);
        #1;
    end
    
    // Return to idle
    RxD = 1;
    repeat(16) @(posedge Clk);
    #1;
end
endtask

// Task to check outputs after frame
task check_frame;
    input [7:0] expected_data;
    input [1:0] expected_error;
    input expected_we;
    integer i;
    reg found_we;
begin
    // Wait for WE_RHR
    found_we = 0;
    for (i = 0; i < 200; i = i + 1) begin
        @(posedge Clk);
        #1;
        if (WE_RHR) begin
            found_we = 1;
            i = 200; // exit loop
        end
    end
    
    if (!found_we) begin
        $fatal(1, "FAIL: WE_RHR not asserted after frame");
    end
    
    // Check data
    if (RD[7:0] !== expected_data) begin
        $fatal(1, "FAIL: Data mismatch. Expected %02h, got %02h", expected_data, RD[7:0]);
    end
    
    // Check error bit
    if (RD[8] !== expected_error[0]) begin
        $fatal(1, "FAIL: Error bit mismatch. Expected %b, got %b", expected_error[0], RD[8]);
    end
    
    // Check WE_RHR
    if (WE_RHR !== expected_we) begin
        $fatal(1, "FAIL: WE_RHR mismatch. Expected %b, got %b", expected_we, WE_RHR);
    end
    
    test_count = test_count + 1;
end
endtask

// Task to check state outputs
task check_state;
    input expected_wait;
    input expected_idle;
    input expected_start;
    input expected_shift;
    input expected_parity;
    input expected_stop;
    input expected_error;
begin
    if (RxWait !== expected_wait) begin
        $fatal(1, "FAIL: RxWait mismatch. Expected %b, got %b", expected_wait, RxWait);
    end
    if (RxIdle !== expected_idle) begin
        $fatal(1, "FAIL: RxIdle mismatch. Expected %b, got %b", expected_idle, RxIdle);
    end
    if (RxStart !== expected_start) begin
        $fatal(1, "FAIL: RxStart mismatch. Expected %b, got %b", expected_start, RxStart);
    end
    if (RxShift !== expected_shift) begin
        $fatal(1, "FAIL: RxShift mismatch. Expected %b, got %b", expected_shift, RxShift);
    end
    if (RxParity !== expected_parity) begin
        $fatal(1, "FAIL: RxParity mismatch. Expected %b, got %b", expected_parity, RxParity);
    end
    if (RxStop !== expected_stop) begin
        $fatal(1, "FAIL: RxStop mismatch. Expected %b, got %b", expected_stop, RxStop);
    end
    if (RxError !== expected_error) begin
        $fatal(1, "FAIL: RxError mismatch. Expected %b, got %b", expected_error, RxError);
    end
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    CE_16x = 0;
    RxD = 1;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    // Test 1: Reset state
    apply_reset;
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 1 PASSED: Reset state");
    
    // Test 2: 7-bit data, no parity, 1 stop bit
    apply_reset;
    send_frame(8'h2A, 0, 0, 0, 2'b00);
    check_frame(8'h2A, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 2 PASSED: 7-bit data, no parity, 1 stop");
    
    // Test 3: 8-bit data, no parity, 1 stop bit
    apply_reset;
    send_frame(8'hA5, 1, 0, 0, 2'b00);
    check_frame(8'hA5, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 3 PASSED: 8-bit data, no parity, 1 stop");
    
    // Test 4: 8-bit data, even parity, 1 stop bit
    apply_reset;
    send_frame(8'h55, 1, 0, 1, 2'b01);
    check_frame(8'h55, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 4 PASSED: 8-bit data, even parity, 1 stop");
    
    // Test 5: 8-bit data, odd parity, 1 stop bit
    apply_reset;
    send_frame(8'hAA, 1, 0, 1, 2'b00);
    check_frame(8'hAA, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 5 PASSED: 8-bit data, odd parity, 1 stop");
    
    // Test 6: 8-bit data, stick 0 parity, 1 stop bit
    apply_reset;
    send_frame(8'h33, 1, 0, 1, 2'b10);
    check_frame(8'h33, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 6 PASSED: 8-bit data, stick 0 parity, 1 stop");
    
    // Test 7: 8-bit data, stick 1 parity, 1 stop bit
    apply_reset;
    send_frame(8'hCC, 1, 0, 1, 2'b11);
    check_frame(8'hCC, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 7 PASSED: 8-bit data, stick 1 parity, 1 stop");
    
    // Test 8: 8-bit data, no parity, 2 stop bits
    apply_reset;
    send_frame(8'h0F, 1, 1, 0, 2'b00);
    check_frame(8'h0F, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 8 PASSED: 8-bit data, no parity, 2 stops");
    
    // Test 9: Parity error detection (even parity, wrong parity bit)
    begin
        integer i;
        reg found_we;
        apply_reset;
        Len = 1; NumStop = 0; ParEn = 1; Par = 2'b01;
        @(posedge Clk); #1;
        RxD = 0; // Start bit
        repeat(16) @(posedge Clk); #1;
        // Send data 0x55 (even parity should be 0)
        RxD = 1; repeat(16) @(posedge Clk); #1;
        RxD = 0; repeat(16) @(posedge Clk); #1;
        RxD = 1; repeat(16) @(posedge Clk); #1;
        RxD = 0; repeat(16) @(posedge Clk); #1;
        RxD = 1; repeat(16) @(posedge Clk); #1;
        RxD = 0; repeat(16) @(posedge Clk); #1;
        RxD = 1; repeat(16) @(posedge Clk); #1;
        RxD = 0; repeat(16) @(posedge Clk); #1;
        // Send wrong parity (1 instead of 0)
        RxD = 1; repeat(16) @(posedge Clk); #1;
        // Stop bit
        RxD = 1; repeat(16) @(posedge Clk); #1;
        RxD = 1; repeat(16) @(posedge Clk); #1;
        
        // Check for error
        found_we = 0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            #1;
            if (WE_RHR) begin
                found_we = 1;
                i = 200;
            end
        end
        if (!found_we) begin
            $fatal(1, "FAIL: WE_RHR not asserted after parity error frame");
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: Parity error not detected. RD[8] = %b", RD[8]);
        end
        if (RD[7:0] !== 8'h55) begin
            $fatal(1, "FAIL: Data mismatch on parity error. Expected 55, got %02h", RD[7:0]);
        end
        test_count = test_count + 1;
        $display("Test 9 PASSED: Parity error detection");
    end
    
    // Test 10: Framing error detection (missing stop bit)
    begin
        integer i;
        reg found_we;
        apply_reset;
        Len = 1; NumStop = 0; ParEn = 0; Par = 2'b00;
        @(posedge Clk); #1;
        RxD = 0; // Start bit
        repeat(16) @(posedge Clk); #1;
        // Send data 0x00
        for (i = 0; i < 8; i = i + 1) begin
            RxD = 0;
            repeat(16) @(posedge Clk); #1;
        end
        // Send 0 instead of stop bit
        RxD = 0;
        repeat(16) @(posedge Clk); #1;
        RxD = 1;
        repeat(16) @(posedge Clk); #1;
        
        // Check for error
        found_we = 0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            #1;
            if (WE_RHR) begin
                found_we = 1;
                i = 200;
            end
        end
        if (!found_we) begin
            $fatal(1, "FAIL: WE_RHR not asserted after framing error frame");
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: Framing error not detected. RD[8] = %b", RD[8]);
        end
        test_count = test_count + 1;
        $display("Test 10 PASSED: Framing error detection");
    end
    
    // Test 11: State transitions during frame
    begin
        integer i;
        apply_reset;
        Len = 1; NumStop = 0; ParEn = 0; Par = 2'b00;
        @(posedge Clk); #1;
        
        // Check idle state
        check_state(1, 1, 0, 0, 0, 0, 0);
        
        // Start bit
        RxD = 0;
        wait_for_state(8'b0000010, 50); // Wait for start state
        check_state(0, 0, 1, 0, 0, 0, 0);
        
        // Wait for shift state
        wait_for_state(8'b0000100, 50);
        check_state(0, 0, 0, 1, 0, 0, 0);
        
        // Send data bits
        for (i = 0; i < 8; i = i + 1) begin
            RxD = 1;
            repeat(16) @(posedge Clk); #1;
        end
        
        // Wait for stop state
        wait_for_state(8'b0010000, 50);
        check_state(0, 0, 0, 0, 0, 1, 0);
        
        // Return to idle
        wait_for_state(8'b0000001, 50);
        check_state(1, 1, 0, 0, 0, 0, 0);
        test_count = test_count + 1;
        $display("Test 11 PASSED: State transitions");
    end
    
    // Test 12: CE_16x gating
    begin
        integer i;
        reg found_we;
        apply_reset;
        Len = 1; NumStop = 0; ParEn = 0; Par = 2'b00;
        CE_16x = 0;
        @(posedge Clk); #1;
        
        // Try to send start bit but CE_16x is low
        RxD = 0;
        repeat(16) @(posedge Clk); #1;
        // Should still be in idle
        check_state(1, 1, 0, 0, 0, 0, 0);
        
        // Enable CE_16x
        CE_16x = 1;
        wait_for_state(8'b0000010, 50); // Wait for start state
        check_state(0, 0, 1, 0, 0, 0, 0);
        
        // Complete frame
        for (i = 0; i < 8; i = i + 1) begin
            RxD = 0;
            repeat(16) @(posedge Clk); #1;
        end
        RxD = 1;
        repeat(16) @(posedge Clk); #1;
        repeat(16) @(posedge Clk); #1;
        
        // Check data received
        found_we = 0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            #1;
            if (WE_RHR) begin
                found_we = 1;
                i = 200;
            end
        end
        if (!found_we) begin
            $fatal(1, "FAIL: WE_RHR not asserted after CE_16x test");
        end
        if (RD[7:0] !== 8'h00) begin
            $fatal(1, "FAIL: Data mismatch in CE_16x test. Expected 00, got %02h", RD[7:0]);
        end
        test_count = test_count + 1;
        $display("Test 12 PASSED: CE_16x gating");
    end
    
    // Test 13: Reset during reception
    begin
        apply_reset;
        Len = 1; NumStop = 0; ParEn = 0; Par = 2'b00;
        @(posedge Clk); #1;
        
        // Start frame
        RxD = 0;
        wait_for_state(8'b0000010, 50); // Wait for start state
        
        // Assert reset mid-frame
        Rst = 1;
        @(posedge Clk); #1;
        check_state(1, 1, 0, 0, 0, 0, 0);
        Rst = 0;
        test_count = test_count + 1;
        $display("Test 13 PASSED: Reset during reception");
    end
    
    // Test 14: 7-bit data with parity
    apply_reset;
    send_frame(8'h2A, 0, 0, 1, 2'b01);
    check_frame(8'h2A, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 14 PASSED: 7-bit data with even parity");
    
    // Test 15: 7-bit data with 2 stop bits
    apply_reset;
    send_frame(8'h15, 0, 1, 0, 2'b00);
    check_frame(8'h15, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 15 PASSED: 7-bit data with 2 stop bits");
    
    // Test 16: All ones data
    apply_reset;
    send_frame(8'hFF, 1, 0, 0, 2'b00);
    check_frame(8'hFF, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 16 PASSED: All ones data");
    
    // Test 17: All zeros data
    apply_reset;
    send_frame(8'h00, 1, 0, 0, 2'b00);
    check_frame(8'h00, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 17 PASSED: All zeros data");
    
    // Test 18: Alternating pattern
    apply_reset;
    send_frame(8'hAA, 1, 0, 0, 2'b00);
    check_frame(8'hAA, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    send_frame(8'h55, 1, 0, 0, 2'b00);
    check_frame(8'h55, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 18 PASSED: Alternating patterns");
    
    // Test 19: Back-to-back frames
    apply_reset;
    send_frame(8'h12, 1, 0, 0, 2'b00);
    check_frame(8'h12, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    send_frame(8'h34, 1, 0, 0, 2'b00);
    check_frame(8'h34, 2'b00, 1);
    wait_for_state(8'b0000001, 100);
    check_state(1, 1, 0, 0, 0, 0, 0);
    $display("Test 19 PASSED: Back-to-back frames");
    
    // Test 20: Error recovery
    begin
        integer i;
        reg found_we;
        apply_reset;
        // Send frame with parity error
        Len = 1; NumStop = 0; ParEn = 1; Par = 2'b01;
        @(posedge Clk); #1;
        RxD = 0; // Start
        repeat(16) @(posedge Clk); #1;
        // Data 0x00 (even parity should be 0)
        for (i = 0; i < 8; i = i + 1) begin
            RxD = 0;
            repeat(16) @(posedge Clk); #1;
        end
        // Wrong parity (1)
        RxD = 1;
        repeat(16) @(posedge Clk); #1;
        // Stop bit
        RxD = 1;
        repeat(16) @(posedge Clk); #1;
        repeat(16) @(posedge Clk); #1;
        
        // Check error
        found_we = 0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            #1;
            if (WE_RHR) begin
                found_we = 1;
                i = 200;
            end
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: Parity error not detected in recovery test");
        end
        
        // Send valid frame after error
        send_frame(8'h5A, 1, 0, 1, 2'b01);
        check_frame(8'h5A, 2'b00, 1);
        wait_for_state(8'b0000001, 100);
        check_state(1, 1, 0, 0, 0, 0, 0);
        $display("Test 20 PASSED: Error recovery");
    end
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
