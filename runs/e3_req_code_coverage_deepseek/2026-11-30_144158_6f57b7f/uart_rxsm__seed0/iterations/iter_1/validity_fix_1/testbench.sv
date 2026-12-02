`timescale 1ns/1ps

module tb_UART_RXSM;

// DUT signals
reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
reg [1:0] Par;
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
    .RxParity(RxParity),
    .RxStop(RxStop),
    .RxError(RxError)
);

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// Task to apply reset with proper timing
task apply_reset();
begin
    Rst = 1;
    CE_16x = 0;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    repeat(5) @(posedge Clk);
    #1;
    // Check reset values while reset is still asserted
    if (dut.RxSM !== 4'b0000) $fatal(1, "[REQ_RESET] FAIL: RxSM not reset to idle");
    if (dut.BCnt !== 4'b0000) $fatal(1, "[REQ_RESET] FAIL: BCnt not reset to 0");
    if (dut.RSR !== 8'b00000000) $fatal(1, "[REQ_RESET] FAIL: RSR not reset to 0");
    if (RD !== 9'b000000000) $fatal(1, "[REQ_RESET] FAIL: RD not reset to 0");
    if (WE_RHR !== 0) $fatal(1, "[REQ_RESET] FAIL: WE_RHR not reset to 0");
    if (RxWait !== 1) $fatal(1, "[REQ_RESET] FAIL: RxWait not set");
    if (RxIdle !== 1) $fatal(1, "[REQ_RESET] FAIL: RxIdle not set");
    if (RxStart !== 0) $fatal(1, "[REQ_RESET] FAIL: RxStart not cleared");
    if (RxShift !== 0) $fatal(1, "[REQ_RESET] FAIL: RxShift not cleared");
    if (RxParity !== 0) $fatal(1, "[REQ_RESET] FAIL: RxParity not cleared");
    if (RxStop !== 0) $fatal(1, "[REQ_RESET] FAIL: RxStop not cleared");
    if (RxError !== 0) $fatal(1, "[REQ_RESET] FAIL: RxError not cleared");
    
    Rst = 0;
    repeat(5) @(posedge Clk);
    #1;
end
endtask

// Task to send a bit with proper timing
task send_bit(input bit_value);
begin
    RxD = bit_value;
    repeat(16) @(posedge Clk);
    #1;
end
endtask

// Task to send a complete UART frame
task send_frame(
    input [7:0] data,
    input bit_count, // 0 for 7-bit, 1 for 8-bit
    input stop_count, // 0 for 1 stop, 1 for 2 stops
    input parity_en,
    input [1:0] parity_type,
    input force_parity_error,
    input force_stop_error
);
reg [7:0] data_bits;
reg parity_bit;
integer i;
begin
    // Start bit
    send_bit(0);
    
    // Data bits (LSB first)
    data_bits = data;
    if (bit_count == 0) begin
        // 7-bit mode
        for (i = 0; i < 7; i = i + 1) begin
            send_bit(data_bits[i]);
        end
    end else begin
        // 8-bit mode
        for (i = 0; i < 8; i = i + 1) begin
            send_bit(data_bits[i]);
        end
    end
    
    // Parity bit if enabled
    if (parity_en) begin
        // Calculate expected parity
        if (parity_type == 2'b00) begin
            // Odd parity
            parity_bit = ^data_bits[6:0];
            if (bit_count == 1) parity_bit = ^data_bits;
        end else if (parity_type == 2'b01) begin
            // Even parity
            parity_bit = ~(^data_bits[6:0]);
            if (bit_count == 1) parity_bit = ~(^data_bits);
        end else if (parity_type == 2'b10) begin
            // Stick parity 0
            parity_bit = 0;
        end else begin
            // Stick parity 1
            parity_bit = 1;
        end
        
        if (force_parity_error) parity_bit = ~parity_bit;
        send_bit(parity_bit);
    end
    
    // Stop bits
    if (stop_count == 0) begin
        // One stop bit
        if (force_stop_error) send_bit(0);
        else send_bit(1);
    end else begin
        // Two stop bits
        if (force_stop_error) send_bit(0);
        else send_bit(1);
        send_bit(1);
    end
    
    // Wait for frame processing
    repeat(32) @(posedge Clk);
    #1;
end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset();
begin
    $display("Test: Reset behavior [REQ_RESET]");
    apply_reset();
    
    // Check reset values after reset is released and settled
    if (dut.RxSM !== 4'b0000) $fatal(1, "[REQ_RESET] FAIL: RxSM not reset to idle");
    if (dut.BCnt !== 4'b0000) $fatal(1, "[REQ_RESET] FAIL: BCnt not reset to 0");
    if (dut.RSR !== 8'b00000000) $fatal(1, "[REQ_RESET] FAIL: RSR not reset to 0");
    if (RD !== 9'b000000000) $fatal(1, "[REQ_RESET] FAIL: RD not reset to 0");
    if (WE_RHR !== 0) $fatal(1, "[REQ_RESET] FAIL: WE_RHR not reset to 0");
    if (RxWait !== 1) $fatal(1, "[REQ_RESET] FAIL: RxWait not set");
    if (RxIdle !== 1) $fatal(1, "[REQ_RESET] FAIL: RxIdle not set");
    if (RxStart !== 0) $fatal(1, "[REQ_RESET] FAIL: RxStart not cleared");
    if (RxShift !== 0) $fatal(1, "[REQ_RESET] FAIL: RxShift not cleared");
    if (RxParity !== 0) $fatal(1, "[REQ_RESET] FAIL: RxParity not cleared");
    if (RxStop !== 0) $fatal(1, "[REQ_RESET] FAIL: RxStop not cleared");
    if (RxError !== 0) $fatal(1, "[REQ_RESET] FAIL: RxError not cleared");
    
    test_count++;
    $display("  Reset test passed");
end
endtask

// Test 2: Start detection [REQ_START_DETECTION]
task test_start_detection();
begin
    $display("Test: Start detection [REQ_START_DETECTION]");
    apply_reset();
    
    // Test waiting for start bit (RxD high)
    CE_16x = 1;
    RxD = 1;
    repeat(32) @(posedge Clk);
    #1;
    if (dut.RxSM !== 4'b0000) $fatal(1, "[REQ_START_DETECTION] FAIL: Should stay in idle with RxD high");
    
    // Test start bit detection
    RxD = 0;
    repeat(16) @(posedge Clk);
    #1;
    if (dut.RxSM !== 4'b0001) $fatal(1, "[REQ_START_DETECTION] FAIL: Should transition to start state");
    
    // Test start bit validation
    repeat(16) @(posedge Clk);
    #1;
    if (dut.RxSM !== 4'b0010) $fatal(1, "[REQ_START_DETECTION] FAIL: Should transition to data state");
    
    test_count++;
    $display("  Start detection test passed");
end
endtask

// Test 3: Data reception 7-bit mode [REQ_DATA_RECEPTION]
task test_data_7bit();
begin
    reg [6:0] test_data;
    integer i;
    $display("Test: 7-bit data reception [REQ_DATA_RECEPTION]");
    apply_reset();
    
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    CE_16x = 1;
    
    // Send 7-bit data 0x55
    test_data = 7'b1010101;
    send_frame({1'b0, test_data}, 0, 0, 0, 2'b00, 0, 0);
    
    // Check data received
    if (RD[7:0] !== {1'b0, test_data}) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 7-bit data mismatch");
    if (WE_RHR !== 1) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not set");
    
    test_count++;
    $display("  7-bit data test passed");
end
endtask

// Test 4: Data reception 8-bit mode [REQ_DATA_RECEPTION]
task test_data_8bit();
begin
    reg [7:0] test_data;
    $display("Test: 8-bit data reception [REQ_DATA_RECEPTION]");
    apply_reset();
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    CE_16x = 1;
    
    // Send 8-bit data 0xA5
    test_data = 8'b10100101;
    send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
    
    // Check data received
    if (RD[7:0] !== test_data) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: 8-bit data mismatch");
    if (WE_RHR !== 1) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not set");
    
    test_count++;
    $display("  8-bit data test passed");
end
endtask

// Test 5: Parity modes [REQ_PARITY]
task test_parity();
begin
    $display("Test: Parity modes [REQ_PARITY]");
    
    // Test odd parity
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    CE_16x = 1;
    send_frame(8'b10101010, 1, 0, 1, 2'b00, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Odd parity no error expected");
    
    // Test even parity
    apply_reset();
    Par = 2'b01;
    send_frame(8'b10101010, 1, 0, 1, 2'b01, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Even parity no error expected");
    
    // Test stick parity 0
    apply_reset();
    Par = 2'b10;
    send_frame(8'b10101010, 1, 0, 1, 2'b10, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Stick parity 0 no error expected");
    
    // Test stick parity 1
    apply_reset();
    Par = 2'b11;
    send_frame(8'b10101010, 1, 0, 1, 2'b11, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Stick parity 1 no error expected");
    
    // Test parity error
    apply_reset();
    Par = 2'b00;
    send_frame(8'b10101010, 1, 0, 1, 2'b00, 1, 0);
    if (RD[8] !== 1) $fatal(1, "[REQ_PARITY] FAIL: Parity error not detected");
    if (RxError !== 1) $fatal(1, "[REQ_PARITY] FAIL: RxError not set for parity error");
    
    test_count++;
    $display("  Parity test passed");
end
endtask

// Test 6: Stop bits [REQ_STOP_BITS]
task test_stop_bits();
begin
    $display("Test: Stop bits [REQ_STOP_BITS]");
    
    // Test one stop bit
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    CE_16x = 1;
    send_frame(8'h55, 1, 0, 0, 2'b00, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: One stop bit no error expected");
    
    // Test two stop bits
    apply_reset();
    NumStop = 1;
    send_frame(8'h55, 1, 1, 0, 2'b00, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: Two stop bits no error expected");
    
    // Test framing error
    apply_reset();
    NumStop = 0;
    send_frame(8'h55, 1, 0, 0, 2'b00, 0, 1);
    if (RD[8] !== 1) $fatal(1, "[REQ_STOP_BITS] FAIL: Framing error not detected");
    if (RxError !== 1) $fatal(1, "[REQ_STOP_BITS] FAIL: RxError not set for framing error");
    
    test_count++;
    $display("  Stop bits test passed");
end
endtask

// Test 7: Error recovery [REQ_ERROR_RECOVERY]
task test_error_recovery();
begin
    $display("Test: Error recovery [REQ_ERROR_RECOVERY]");
    
    // Test recovery after parity error
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    CE_16x = 1;
    
    // Send frame with parity error
    send_frame(8'h55, 1, 0, 1, 2'b00, 1, 0);
    
    // Check error state
    if (dut.RxSM !== 4'b0110) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not in error state");
    
    // Wait for recovery
    repeat(32) @(posedge Clk);
    #1;
    
    // Should return to idle
    if (dut.RxSM !== 4'b0000) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not recovered to idle");
    
    // Send valid frame after error
    send_frame(8'hAA, 1, 0, 1, 2'b00, 0, 0);
    if (RD[8] !== 0) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Valid frame after error not received");
    
    test_count++;
    $display("  Error recovery test passed");
end
endtask

// Test 8: Output enable/disable [REQ_RECEIVE_OUTPUT]
task test_output();
begin
    $display("Test: Output enable/disable [REQ_RECEIVE_OUTPUT]");
    
    // Test output disabled (no valid frame)
    apply_reset();
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    // No frame sent, WE_RHR should be 0
    if (WE_RHR !== 0) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR should be 0 with no frame");
    
    // Test valid output
    send_frame(8'h3C, 1, 0, 0, 2'b00, 0, 0);
    if (RD[7:0] !== 8'h3C) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Data output mismatch");
    if (WE_RHR !== 1) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR not set for valid frame");
    
    // Test zero data
    apply_reset();
    send_frame(8'h00, 1, 0, 0, 2'b00, 0, 0);
    if (RD[7:0] !== 8'h00) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Zero data output mismatch");
    
    // Test error output
    apply_reset();
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'h55, 1, 0, 1, 2'b00, 1, 0);
    if (RD[8] !== 1) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Error bit not set in output");
    
    test_count++;
    $display("  Output test passed");
end
endtask

// Test 9: CE_16x and timing [REQ_RECEIVE_TIMING]
task test_timing();
begin
    $display("Test: CE_16x and timing [REQ_RECEIVE_TIMING]");
    
    // Test with CE_16x disabled
    apply_reset();
    CE_16x = 0;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    // Try to send frame with CE_16x disabled
    RxD = 0;
    repeat(32) @(posedge Clk);
    #1;
    if (dut.RxSM !== 4'b0000) $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: FSM should not advance with CE_16x disabled");
    
    // Test with CE_16x enabled
    CE_16x = 1;
    repeat(16) @(posedge Clk);
    #1;
    if (dut.RxSM === 4'b0000) $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: FSM should advance with CE_16x enabled");
    
    test_count++;
    $display("  Timing test passed");
end
endtask

// Main test sequence
initial begin
    $display("Starting UART_RXSM testbench");
    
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

endmodule
