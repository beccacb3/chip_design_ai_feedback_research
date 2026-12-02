`timescale 1ns/1ps

module tb_UART_RXSM;

// DUT signals
reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
reg [1:0] Par;
reg RxD;
wire [8:0] RD;
wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

// Testbench control
integer test_count = 0;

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

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// Task to apply reset with proper settling time
task apply_reset();
begin
    Rst = 1;
    CE_16x = 0;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    // Hold reset for multiple clock cycles
    repeat(3) @(posedge Clk);
    #1;
    Rst = 0;
    // Wait for reset to propagate through sequential logic
    repeat(3) @(posedge Clk);
    #1;
    // Provide CE_16x pulse to allow FSM to reach idle state
    CE_16x = 1;
    @(posedge Clk);
    #1;
    CE_16x = 0;
    repeat(2) @(posedge Clk);
    #1;
end
endtask

// Task to send a bit with proper timing
task send_bit(input bit_value);
begin
    RxD = bit_value;
    // Wait for 16 CE_16x cycles (one bit period)
    repeat(16) begin
        @(posedge Clk);
        #1;
        CE_16x = 1;
        @(posedge Clk);
        #1;
        CE_16x = 0;
    end
end
endtask

// Task to send a complete UART frame
task send_frame(
    input [7:0] data,
    input len_8bit,
    input num_stop,
    input par_en,
    input [1:0] par_type,
    input force_parity_error,
    input force_frame_error
);
integer i;
reg parity_bit;
reg [7:0] data_bits;
integer num_data_bits;
begin
    // Start bit
    send_bit(0);
    
    // Data bits
    num_data_bits = len_8bit ? 8 : 7;
    data_bits = data;
    for (i = 0; i < num_data_bits; i++) begin
        send_bit(data_bits[i]);
    end
    
    // Parity bit if enabled
    if (par_en) begin
        // Calculate expected parity
        case (par_type)
            2'b00: parity_bit = ^data_bits[6:0]; // odd
            2'b01: parity_bit = ~(^data_bits[6:0]); // even
            2'b10: parity_bit = 0; // stick 0
            2'b11: parity_bit = 1; // stick 1
        endcase
        if (force_parity_error) parity_bit = ~parity_bit;
        send_bit(parity_bit);
    end
    
    // Stop bits
    if (num_stop == 0) begin
        send_bit(force_frame_error ? 0 : 1);
    end else begin
        send_bit(force_frame_error ? 0 : 1);
        send_bit(1);
    end
end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset();
begin
    test_count++;
    apply_reset();
    
    // Check observable reset values
    if (RD !== 9'b000000000) begin
        $fatal(1, "[REQ_RESET] FAIL: Output data not reset");
    end
    if (WE_RHR !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Write enable not reset");
    end
    if (RxIdle !== 1) begin
        $fatal(1, "[REQ_RESET] FAIL: Idle signal not set");
    end
    if (RxWait !== 1) begin
        $fatal(1, "[REQ_RESET] FAIL: Wait signal not set");
    end
    if (RxStart !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Start signal not cleared");
    end
    if (RxShift !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Shift signal not cleared");
    end
    if (RxParity !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Parity signal not cleared");
    end
    if (RxStop !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Stop signal not cleared");
    end
    if (RxError !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Error signal not cleared");
    end
    $display("Test %0d: Reset test passed", test_count);
end
endtask

// Test 2: Start detection [REQ_START_DETECTION]
task test_start_detection();
begin
    test_count++;
    apply_reset();
    
    // Test waiting for start bit (RxD high)
    RxD = 1;
    repeat(10) @(posedge Clk);
    #1;
    if (RxIdle !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: Should be in idle state");
    end
    if (RxWait !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: Should be waiting for start");
    end
    
    // Test start bit detection
    RxD = 0;
    CE_16x = 1;
    @(posedge Clk);
    #1;
    CE_16x = 0;
    
    // Check that we moved to start state
    if (RxStart !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: Start bit not detected");
    end
    if (RxIdle !== 0) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: Idle not cleared after start");
    end
    if (RxWait !== 0) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: Wait not cleared after start");
    end
    
    $display("Test %0d: Start detection test passed", test_count);
end
endtask

// Test 3: Data reception [REQ_DATA_RECEPTION]
task test_data_reception();
begin
    test_count++;
    apply_reset();
    
    // Test 7-bit mode
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    
    // Send frame with 7-bit data
    send_frame(8'b01010101, 0, 0, 0, 2'b00, 0, 0);
    
    // Wait for reception to complete
    wait(WE_RHR == 1);
    #1;
    
    // Check received data (7 bits)
    if (RD[6:0] !== 7'b1010101) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 7-bit data reception incorrect");
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit should be 0 for valid frame");
    end
    
    // Test 8-bit mode
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    send_frame(8'b11001100, 1, 0, 0, 2'b00, 0, 0);
    
    wait(WE_RHR == 1);
    #1;
    
    if (RD[7:0] !== 8'b11001100) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 8-bit data reception incorrect");
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit should be 0 for valid frame");
    end
    
    $display("Test %0d: Data reception test passed", test_count);
end
endtask

// Test 4: Parity modes [REQ_PARITY]
task test_parity();
begin
    test_count++;
    
    // Test odd parity
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00; // odd
    
    send_frame(8'b10101010, 1, 0, 1, 2'b00, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: Odd parity error not detected");
    end
    
    // Test even parity
    apply_reset();
    Par = 2'b01; // even
    send_frame(8'b10101010, 1, 0, 1, 2'b01, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: Even parity error not detected");
    end
    
    // Test stick parity 0
    apply_reset();
    Par = 2'b10; // stick 0
    send_frame(8'b10101010, 1, 0, 1, 2'b10, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: Stick parity 0 error not detected");
    end
    
    // Test stick parity 1
    apply_reset();
    Par = 2'b11; // stick 1
    send_frame(8'b10101010, 1, 0, 1, 2'b11, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: Stick parity 1 error not detected");
    end
    
    // Test parity error detection
    apply_reset();
    Par = 2'b00; // odd
    send_frame(8'b10101010, 1, 0, 1, 2'b00, 1, 0); // force parity error
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_PARITY] FAIL: Parity error not flagged");
    end
    
    $display("Test %0d: Parity test passed", test_count);
end
endtask

// Test 5: Stop bits [REQ_STOP_BITS]
task test_stop_bits();
begin
    test_count++;
    
    // Test one stop bit
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    send_frame(8'b11110000, 1, 0, 0, 2'b00, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: One stop bit error");
    end
    
    // Test two stop bits
    apply_reset();
    NumStop = 1;
    send_frame(8'b11110000, 1, 1, 0, 2'b00, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: Two stop bits error");
    end
    
    // Test invalid stop bit (framing error)
    apply_reset();
    NumStop = 0;
    send_frame(8'b11110000, 1, 0, 0, 2'b00, 0, 1); // force frame error
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: Framing error not detected");
    end
    
    $display("Test %0d: Stop bits test passed", test_count);
end
endtask

// Test 6: Error recovery [REQ_ERROR_RECOVERY]
task test_error_recovery();
begin
    test_count++;
    
    // Test error state and recovery
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    
    // Send frame with parity error
    send_frame(8'b10101010, 1, 0, 1, 2'b00, 1, 0);
    wait(WE_RHR == 1);
    #1;
    
    // Check error output
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Error bit not set");
    end
    if (RxError !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: RxError not asserted");
    end
    
    // Wait for recovery to idle
    wait(RxError == 0);
    #1;
    if (RxIdle !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not back to idle after recovery");
    end
    if (RxWait !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not waiting after recovery");
    end
    
    // Verify can receive next frame after error
    send_frame(8'b11001100, 1, 0, 1, 2'b00, 0, 0);
    wait(WE_RHR == 1);
    #1;
    if (RD[7:0] !== 8'b11001100) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Cannot receive after error recovery");
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Error bit should be 0 for valid frame after recovery");
    end
    
    $display("Test %0d: Error recovery test passed", test_count);
end
endtask

// Test 7: Output enable [REQ_RECEIVE_OUTPUT]
task test_output();
begin
    test_count++;
    
    // Test valid output
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    send_frame(8'b10101010, 1, 0, 0, 2'b00, 0, 0);
    wait(WE_RHR == 1);
    #1;
    
    if (RD[7:0] !== 8'b10101010) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Output data incorrect");
    end
    if (WE_RHR !== 1) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR not asserted");
    end
    
    // Test output disabled (no frame)
    apply_reset();
    if (WE_RHR !== 0) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR should be 0 after reset");
    end
    
    // Test error output enabled
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'b10101010, 1, 0, 1, 2'b00, 1, 0); // force parity error
    wait(WE_RHR == 1);
    #1;
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Error output not enabled");
    end
    
    $display("Test %0d: Output test passed", test_count);
end
endtask

// Test 8: Timing and CE_16x [REQ_RECEIVE_TIMING]
task test_timing();
begin
    test_count++;
    
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    // Test that CE_16x controls sampling
    // Send start bit without CE_16x
    RxD = 0;
    repeat(10) @(posedge Clk);
    #1;
    if (RxStart !== 0) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: State changed without CE_16x");
    end
    if (RxIdle !== 1) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Idle not maintained without CE_16x");
    end
    
    // Now enable CE_16x
    CE_16x = 1;
    @(posedge Clk);
    #1;
    CE_16x = 0;
    
    if (RxStart !== 1) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: State not changed with CE_16x");
    end
    
    $display("Test %0d: Timing test passed", test_count);
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    CE_16x = 0;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    
    // Run all tests
    test_reset();
    test_start_detection();
    test_data_reception();
    test_parity();
    test_stop_bits();
    test_error_recovery();
    test_output();
    test_timing();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
