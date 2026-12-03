`timescale 1ns/1ps

module tb_UART_RXSM;

// DUT signals
reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
reg [1:0] Par;
wire [8:0] RD;
wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

// Testbench control
integer errors = 0;
integer test_id = 0;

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

// Task to apply reset and wait for FSM to settle
task apply_reset();
begin
    Rst = 1;
    CE_16x = 0;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    // Wait for reset to propagate through sequential logic
    repeat(3) @(posedge Clk);
    #1;
    // Check reset values after reset has settled
    if (RD !== 9'b0) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_asserted - RD expected 0 got %0h", RD);
    end
    if (WE_RHR !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_asserted - WE_RHR expected 0 got %0d", WE_RHR);
    end
    Rst = 0;
    // Wait for FSM to settle into idle state
    repeat(5) @(posedge Clk);
    #1;
end
endtask

// Task to wait for a specific number of clock cycles
task wait_cycles(input integer cycles);
begin
    repeat(cycles) @(posedge Clk);
    #1;
end
endtask

// Task to send a UART frame
task send_frame(
    input [7:0] data,
    input integer data_len, // 7 or 8
    input integer stop_bits, // 1 or 2
    input integer parity_en,
    input [1:0] parity_type,
    input bit force_parity_error,
    input bit force_stop_error
);
begin
    integer i;
    bit parity_bit;
    bit expected_parity;
    
    // Start bit
    RxD = 0;
    wait_cycles(16);
    
    // Data bits (LSB first)
    for (i = 0; i < data_len; i++) begin
        RxD = data[i];
        wait_cycles(16);
    end
    
    // Parity bit if enabled
    if (parity_en) begin
        // Calculate expected parity
        expected_parity = 0;
        for (i = 0; i < data_len; i++) begin
            expected_parity = expected_parity ^ data[i];
        end
        
        case (parity_type)
            2'b00: expected_parity = ~expected_parity; // odd
            2'b01: expected_parity = expected_parity;  // even
            2'b10: expected_parity = 0;                // stick 0
            2'b11: expected_parity = 1;                // stick 1
        endcase
        
        parity_bit = force_parity_error ? ~expected_parity : expected_parity;
        RxD = parity_bit;
        wait_cycles(16);
    end
    
    // Stop bits
    if (force_stop_error) begin
        RxD = 0; // Invalid stop bit
    end else begin
        RxD = 1;
    end
    wait_cycles(16);
    
    if (stop_bits == 2) begin
        if (force_stop_error) begin
            RxD = 0; // Invalid second stop bit
        end else begin
            RxD = 1;
        end
        wait_cycles(16);
    end
    
    // Return to idle
    RxD = 1;
    wait_cycles(16);
end
endtask

// Task to check state outputs
task check_state(
    input string state_name,
    input bit exp_wait,
    input bit exp_idle,
    input bit exp_start,
    input bit exp_shift,
    input bit exp_parity,
    input bit exp_stop,
    input bit exp_error
);
begin
    if (RxWait !== exp_wait) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxWait expected %0d got %0d", state_name, exp_wait, RxWait);
    end
    if (RxIdle !== exp_idle) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxIdle expected %0d got %0d", state_name, exp_idle, RxIdle);
    end
    if (RxStart !== exp_start) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxStart expected %0d got %0d", state_name, exp_start, RxStart);
    end
    if (RxShift !== exp_shift) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxShift expected %0d got %0d", state_name, exp_shift, RxShift);
    end
    if (RxParity !== exp_parity) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxParity expected %0d got %0d", state_name, exp_parity, RxParity);
    end
    if (RxStop !== exp_stop) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxStop expected %0d got %0d", state_name, exp_stop, RxStop);
    end
    if (RxError !== exp_error) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: %s state - RxError expected %0d got %0d", state_name, exp_error, RxError);
    end
end
endtask

// Test 1: Reset behavior
task test_reset();
begin
    test_id = 1;
    $display("Test %0d: Reset behavior", test_id);
    
    apply_reset();
    
    // Check reset released state - FSM should be in idle/wait state
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_released - should be in wait or idle state, RxWait=%0d RxIdle=%0d", RxWait, RxIdle);
    end
    if (RxStart !== 0 || RxShift !== 0 || RxParity !== 0 || RxStop !== 0 || RxError !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_released - unexpected state outputs");
    end
    
    // Check reset released state after additional cycles
    wait_cycles(1);
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_released - should be in wait/idle state after settling");
    end
end
endtask

// Test 2: Start bit detection
task test_start_detection();
begin
    test_id = 2;
    $display("Test %0d: Start bit detection", test_id);
    
    apply_reset();
    wait_cycles(1);
    
    // Check waiting high state - should be in wait or idle
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: waiting_high - should be in wait/idle state");
    end
    
    // Idle low should not trigger start
    RxD = 0;
    wait_cycles(1);
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: idle_low - should still be in wait/idle state");
    end
    
    // Start low with CE_16x
    CE_16x = 1;
    wait_cycles(1);
    if (RxStart !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: start_low - RxStart expected 1 got %0d", RxStart);
    end
    
    // Start high should not be detected
    RxD = 1;
    wait_cycles(1);
    if (RxStart !== 1) begin
        $fatal(1, "[REQ_START_DETECTION] FAIL: start_high - RxStart expected 1 got %0d", RxStart);
    end
    
    CE_16x = 0;
end
endtask

// Test 3: Data reception - 7-bit mode
task test_data_7bit();
begin
    test_id = 3;
    $display("Test %0d: Data reception 7-bit mode", test_id);
    
    apply_reset();
    wait_cycles(1);
    
    Len = 0; // 7-bit mode
    NumStop = 0; // 1 stop bit
    ParEn = 0; // No parity
    CE_16x = 1;
    
    // Send 7-bit data 0x55
    send_frame(8'h55, 7, 1, 0, 2'b00, 0, 0);
    
    // Check data output
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: length_zero - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (WE_RHR !== 1) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: length_zero - WE_RHR expected 1 got %0d", WE_RHR);
    end
    
    // Check state after reception
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: receive_zero - should be in wait/idle state");
    end
    
    // Send another frame
    send_frame(8'hAA, 7, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'hAA) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: receive_zero - RD expected 0xAA got %0h", RD[7:0]);
    end
end
endtask

// Test 4: Data reception - 8-bit mode
task test_data_8bit();
begin
    test_id = 4;
    $display("Test %0d: Data reception 8-bit mode", test_id);
    
    apply_reset();
    wait_cycles(1);
    
    Len = 1; // 8-bit mode
    NumStop = 0; // 1 stop bit
    ParEn = 0; // No parity
    CE_16x = 1;
    
    // Send 8-bit data 0x55
    send_frame(8'h55, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: length_one - RD expected 0x55 got %0h", RD[7:0]);
    end
    
    // Send 8-bit data 0xAA
    send_frame(8'hAA, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'hAA) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: receive_one - RD expected 0xAA got %0h", RD[7:0]);
    end
    
    // Check last bit reception
    send_frame(8'hFF, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'hFF) begin
        $fatal(1, "[REQ_DATA_RECEPTION] FAIL: last_bit_eight - RD expected 0xFF got %0h", RD[7:0]);
    end
end
endtask

// Test 5: Parity modes
task test_parity();
begin
    test_id = 5;
    $display("Test %0d: Parity modes", test_id);
    
    // Test odd parity
    apply_reset();
    wait_cycles(1);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00; // Odd
    CE_16x = 1;
    
    // Data 0x55 (even number of 1s), odd parity should be 1
    send_frame(8'h55, 8, 1, 1, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_PARITY] FAIL: odd_mode - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: odd_mode - error bit expected 0 got %0d", RD[8]);
    end
    
    // Test even parity
    apply_reset();
    wait_cycles(1);
    
    Par = 2'b01; // Even
    CE_16x = 1;
    
    // Data 0x55 (even number of 1s), even parity should be 0
    send_frame(8'h55, 8, 1, 1, 2'b01, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_PARITY] FAIL: even_mode - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: even_mode - error bit expected 0 got %0d", RD[8]);
    end
    
    // Test stick parity 0
    apply_reset();
    wait_cycles(1);
    
    Par = 2'b10; // Stick 0
    CE_16x = 1;
    
    send_frame(8'h55, 8, 1, 1, 2'b10, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_PARITY] FAIL: stick_mode_zero - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: stick_mode_zero - error bit expected 0 got %0d", RD[8]);
    end
    
    // Test stick parity 1
    apply_reset();
    wait_cycles(1);
    
    Par = 2'b11; // Stick 1
    CE_16x = 1;
    
    send_frame(8'h55, 8, 1, 1, 2'b11, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_PARITY] FAIL: stick_mode_one - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: stick_mode_one - error bit expected 0 got %0d", RD[8]);
    end
    
    // Test parity error
    apply_reset();
    wait_cycles(1);
    
    Par = 2'b00; // Odd
    CE_16x = 1;
    
    // Force parity error
    send_frame(8'h55, 8, 1, 1, 2'b00, 1, 0);
    
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_PARITY] FAIL: parity_error - error bit expected 1 got %0d", RD[8]);
    end
    if (RxError !== 1) begin
        $fatal(1, "[REQ_PARITY] FAIL: parity_error - RxError expected 1 got %0d", RxError);
    end
    
    // Test no parity error
    apply_reset();
    wait_cycles(1);
    
    Par = 2'b00; // Odd
    CE_16x = 1;
    
    send_frame(8'h55, 8, 1, 1, 2'b00, 0, 0);
    
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_PARITY] FAIL: parity_no_error - error bit expected 0 got %0d", RD[8]);
    end
end
endtask

// Test 6: Stop bits
task test_stop_bits();
begin
    test_id = 6;
    $display("Test %0d: Stop bits", test_id);
    
    // Test 1 stop bit
    apply_reset();
    wait_cycles(1);
    
    Len = 1;
    NumStop = 0; // 1 stop bit
    ParEn = 0;
    CE_16x = 1;
    
    send_frame(8'h55, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: one_stop_mode - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: one_stop_mode - error bit expected 0 got %0d", RD[8]);
    end
    
    // Test 2 stop bits
    apply_reset();
    wait_cycles(1);
    
    NumStop = 1; // 2 stop bits
    CE_16x = 1;
    
    send_frame(8'h55, 8, 2, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: two_stop_mode - RD expected 0x55 got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: two_stop_mode - error bit expected 0 got %0d", RD[8]);
    end
    
    // Test invalid stop bit
    apply_reset();
    wait_cycles(1);
    
    NumStop = 0; // 1 stop bit
    CE_16x = 1;
    
    send_frame(8'h55, 8, 1, 0, 2'b00, 0, 1); // Force stop error
    
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: invalid_stop - error bit expected 1 got %0d", RD[8]);
    end
    if (RxError !== 1) begin
        $fatal(1, "[REQ_STOP_BITS] FAIL: invalid_stop - RxError expected 1 got %0d", RxError);
    end
end
endtask

// Test 7: Error recovery
task test_error_recovery();
begin
    test_id = 7;
    $display("Test %0d: Error recovery", test_id);
    
    apply_reset();
    wait_cycles(1);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00; // Odd
    CE_16x = 1;
    
    // Force parity error
    send_frame(8'h55, 8, 1, 1, 2'b00, 1, 0);
    
    // Check error state
    if (RxError !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: error_state - RxError expected 1 got %0d", RxError);
    end
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: error_output - RD[8] expected 1 got %0d", RD[8]);
    end
    
    // Wait for recovery
    wait_cycles(32);
    
    // Check waiting state
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: waiting_state - should be in wait/idle state");
    end
    
    // Send valid frame to verify recovery
    send_frame(8'hAA, 8, 1, 1, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'hAA) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: waiting_state - RD expected 0xAA got %0h", RD[7:0]);
    end
    if (RD[8] !== 0) begin
        $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: waiting_state - error bit expected 0 got %0d", RD[8]);
    end
end
endtask

// Test 8: Output enable and data transfer
task test_output();
begin
    test_id = 8;
    $display("Test %0d: Output enable and data transfer", test_id);
    
    apply_reset();
    wait_cycles(1);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    CE_16x = 1;
    
    // Test valid output with zero data
    send_frame(8'h00, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'h00) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: valid_output_zero - RD expected 0x00 got %0h", RD[7:0]);
    end
    if (WE_RHR !== 1) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: valid_output_zero - WE_RHR expected 1 got %0d", WE_RHR);
    end
    
    // Test valid output with nonzero data
    send_frame(8'hA5, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'hA5) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: valid_output_nonzero - RD expected 0xA5 got %0h", RD[7:0]);
    end
    if (WE_RHR !== 1) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: valid_output_nonzero - WE_RHR expected 1 got %0d", WE_RHR);
    end
    
    // Test error output
    ParEn = 1;
    Par = 2'b00; // Odd
    send_frame(8'h55, 8, 1, 1, 2'b00, 1, 0); // Force parity error
    
    if (RD[8] !== 1) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: error_output_enabled - RD[8] expected 1 got %0d", RD[8]);
    end
    if (WE_RHR !== 1) begin
        $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: error_output_enabled - WE_RHR expected 1 got %0d", WE_RHR);
    end
end
endtask

// Test 9: CE_16x and timing control
task test_timing();
begin
    test_id = 9;
    $display("Test %0d: CE_16x and timing control", test_id);
    
    apply_reset();
    wait_cycles(1);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    CE_16x = 0; // Disable sampling
    
    // Try to send data but CE_16x is disabled
    RxD = 0;
    wait_cycles(16);
    
    // Should still be in wait state
    if (RxWait !== 1 && RxIdle !== 1) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: sampling_disabled - should be in wait/idle state");
    end
    
    // Enable CE_16x
    CE_16x = 1;
    wait_cycles(1);
    
    // Should detect start bit
    if (RxStart !== 1) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: sampling_enabled - RxStart expected 1 got %0d", RxStart);
    end
    
    // Complete the frame
    send_frame(8'h55, 8, 1, 0, 2'b00, 0, 0);
    
    if (RD[7:0] !== 8'h55) begin
        $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: fsm_enabled - RD expected 0x55 got %0h", RD[7:0]);
    end
end
endtask

// Main test sequence
initial begin
    $display("Starting UART_RXSM testbench");
    
    // Run all tests
    test_reset();
    test_start_detection();
    test_data_7bit();
    test_data_8bit();
    test_parity();
    test_stop_bits();
    test_error_recovery();
    test_output();
    test_timing();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
