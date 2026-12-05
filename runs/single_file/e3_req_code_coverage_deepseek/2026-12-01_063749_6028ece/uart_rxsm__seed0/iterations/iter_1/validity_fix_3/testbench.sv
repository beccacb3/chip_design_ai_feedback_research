`timescale 1ns/1ps

module tb_UART_RXSM;

// DUT signals
reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
reg [1:0] Par;
wire [8:0] RD;
wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

// Testbench control
integer errors = 0;
integer test_count = 0;
reg [7:0] tx_data;
reg tx_parity;
reg [1:0] tx_stop_bits;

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

// Task: Reset DUT and wait for idle state
task reset_dut;
begin
    Rst = 1;
    CE_16x = 0;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    @(posedge Clk);
    #1;
    Rst = 0;
    @(posedge Clk);
    #1;
    CE_16x = 1;
    // Wait for receiver to enter waiting state
    repeat (20) @(posedge Clk);
    #1;
    if (RxWait !== 1)
        $fatal(1, "[REQ_RESET] reset_released: Should be waiting after reset");
end
endtask

// Task: Send one UART frame
task send_frame;
    input [7:0] data;
    input [1:0] stop_bits;
    input parity_en;
    input [1:0] parity_type;
    input [7:0] data_len; // 7 or 8
    input bit_error; // 1 to inject error
begin
    integer i;
    reg parity_bit;
    reg [7:0] actual_data;
    
    actual_data = data;
    if (data_len == 7)
        actual_data = data & 7'h7F;
    
    // Calculate parity
    if (parity_en) begin
        case (parity_type)
            2'b00: parity_bit = ^actual_data; // odd
            2'b01: parity_bit = ~^actual_data; // even
            2'b10: parity_bit = 0; // stick 0
            2'b11: parity_bit = 1; // stick 1
        endcase
        if (bit_error)
            parity_bit = ~parity_bit;
    end
    
    // Start bit
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    
    // Data bits (LSB first)
    for (i = 0; i < (data_len == 7 ? 7 : 8); i++) begin
        RxD = actual_data[i];
        repeat (16) @(posedge Clk);
        #1;
    end
    
    // Parity bit
    if (parity_en) begin
        RxD = parity_bit;
        repeat (16) @(posedge Clk);
        #1;
    end
    
    // Stop bits
    if (stop_bits == 2'b01) begin
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
    end else if (stop_bits == 2'b10) begin
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
    end
    
    // Return to idle
    RxD = 1;
    repeat (16) @(posedge Clk);
    #1;
end
endtask

// Task: Check reset behavior
task check_reset;
begin
    // [REQ_RESET] reset_asserted
    Rst = 1;
    CE_16x = 1;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    @(posedge Clk);
    #1;
    if (RD !== 9'b0 || WE_RHR !== 0)
        $fatal(1, "[REQ_RESET] reset_asserted: Reset values incorrect");
    
    // [REQ_RESET] reset_released
    Rst = 0;
    @(posedge Clk);
    #1;
    // After reset release, receiver should be in waiting state
    if (RxWait !== 1)
        $fatal(1, "[REQ_RESET] reset_released: Should be waiting after reset");
end
endtask

// Task: Check receive timing
task check_timing;
begin
    // [REQ_RECEIVE_TIMING] sampling_disabled
    reset_dut;
    CE_16x = 0;
    RxD = 0;
    repeat (20) @(posedge Clk);
    #1;
    if (RxStart !== 0)
        $fatal(1, "[REQ_RECEIVE_TIMING] sampling_disabled: Start not detected without CE_16x");
    
    // [REQ_RECEIVE_TIMING] sampling_enabled
    // Reset DUT to ensure clean state
    reset_dut;
    CE_16x = 1;
    // Ensure RxD is high and receiver is waiting
    RxD = 1;
    repeat (20) @(posedge Clk);
    #1;
    if (RxWait !== 1)
        $fatal(1, "[REQ_RECEIVE_TIMING] sampling_enabled: Not in waiting state");
    
    // Drive start bit
    RxD = 0;
    // Wait for full start bit period (16 cycles)
    repeat (16) @(posedge Clk);
    #1;
    if (RxStart !== 1)
        $fatal(1, "[REQ_RECEIVE_TIMING] sampling_enabled: Start not detected with CE_16x");
    
    // [REQ_RECEIVE_TIMING] terminal_count
    // Continue from start state, send 8 data bits
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    // Send 8 bits
    for (integer i = 0; i < 8; i++) begin
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
    end
    if (RxShift !== 1)
        $fatal(1, "[REQ_RECEIVE_TIMING] terminal_count: Not in shift state");
    
    // [REQ_RECEIVE_TIMING] fsm_enabled
    RxD = 1;
    repeat (16) @(posedge Clk);
    #1;
    if (RxStop !== 1)
        $fatal(1, "[REQ_RECEIVE_TIMING] fsm_enabled: Not in stop state");
end
endtask

// Task: Check start detection
task check_start_detection;
begin
    // [REQ_START_DETECTION] waiting_high
    reset_dut;
    CE_16x = 1;
    RxD = 1;
    repeat (20) @(posedge Clk);
    #1;
    if (RxWait !== 1)
        $fatal(1, "[REQ_START_DETECTION] waiting_high: Should be waiting with RxD high");
    
    // [REQ_START_DETECTION] idle_low
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    if (RxStart !== 1)
        $fatal(1, "[REQ_START_DETECTION] idle_low: Start not detected on falling edge");
    
    // [REQ_START_DETECTION] start_low
    if (RxD !== 0)
        $fatal(1, "[REQ_START_DETECTION] start_low: RxD should be low in start state");
    
    // [REQ_START_DETECTION] start_high
    RxD = 1;
    repeat (16) @(posedge Clk);
    #1;
    if (RxShift !== 1)
        $fatal(1, "[REQ_START_DETECTION] start_high: Should transition to shift state");
end
endtask

// Task: Check data reception
task check_data_reception;
begin
    reg [7:0] expected_data;
    
    // [REQ_DATA_RECEPTION] length_zero (7-bit mode)
    reset_dut;
    CE_16x = 1;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    expected_data = 8'h55;
    send_frame(expected_data, 2'b01, 0, 2'b00, 7, 0);
    #1;
    if (WE_RHR !== 1)
        $fatal(1, "[REQ_DATA_RECEPTION] length_zero: WE_RHR not asserted");
    if (RD[7:0] !== (expected_data & 7'h7F))
        $fatal(1, "[REQ_DATA_RECEPTION] length_zero: Data mismatch");
    
    // [REQ_DATA_RECEPTION] length_one (8-bit mode)
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    expected_data = 8'hA5;
    send_frame(expected_data, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (WE_RHR !== 1)
        $fatal(1, "[REQ_DATA_RECEPTION] length_one: WE_RHR not asserted");
    if (RD[7:0] !== expected_data)
        $fatal(1, "[REQ_DATA_RECEPTION] length_one: Data mismatch");
    
    // [REQ_DATA_RECEPTION] receive_zero
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h00, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[7:0] !== 8'h00)
        $fatal(1, "[REQ_DATA_RECEPTION] receive_zero: Zero data mismatch");
    
    // [REQ_DATA_RECEPTION] receive_one
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'hFF, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[7:0] !== 8'hFF)
        $fatal(1, "[REQ_DATA_RECEPTION] receive_one: All ones data mismatch");
    
    // [REQ_DATA_RECEPTION] last_bit_seven
    reset_dut;
    CE_16x = 1;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h7F, 2'b01, 0, 2'b00, 7, 0);
    #1;
    if (RD[7:0] !== 8'h7F)
        $fatal(1, "[REQ_DATA_RECEPTION] last_bit_seven: 7-bit max value mismatch");
    
    // [REQ_DATA_RECEPTION] last_bit_eight
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h80, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[7:0] !== 8'h80)
        $fatal(1, "[REQ_DATA_RECEPTION] last_bit_eight: 8-bit MSB set mismatch");
end
endtask

// Task: Check parity
task check_parity;
begin
    // [REQ_PARITY] parity_disabled
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h55, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_PARITY] parity_disabled: Error bit should be 0");
    
    // [REQ_PARITY] odd_mode
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'h55, 2'b01, 1, 2'b00, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_PARITY] odd_mode: No error expected for odd parity");
    
    // [REQ_PARITY] even_mode
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b01;
    send_frame(8'h55, 2'b01, 1, 2'b01, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_PARITY] even_mode: No error expected for even parity");
    
    // [REQ_PARITY] stick_mode_zero
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b10;
    send_frame(8'h55, 2'b01, 1, 2'b10, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_PARITY] stick_mode_zero: No error expected for stick 0");
    
    // [REQ_PARITY] stick_mode_one
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b11;
    send_frame(8'h55, 2'b01, 1, 2'b11, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_PARITY] stick_mode_one: No error expected for stick 1");
    
    // [REQ_PARITY] parity_error
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'h55, 2'b01, 1, 2'b00, 8, 1);
    #1;
    if (RD[8] !== 1)
        $fatal(1, "[REQ_PARITY] parity_error: Error expected for bad parity");
    
    // [REQ_PARITY] parity_no_error
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'h55, 2'b01, 1, 2'b00, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_PARITY] parity_no_error: No error expected for good parity");
end
endtask

// Task: Check stop bits
task check_stop_bits;
begin
    // [REQ_STOP_BITS] one_stop_mode
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h55, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_STOP_BITS] one_stop_mode: No error expected for 1 stop bit");
    
    // [REQ_STOP_BITS] two_stop_mode
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 1;
    ParEn = 0;
    send_frame(8'h55, 2'b10, 0, 2'b00, 8, 0);
    #1;
    if (RD[8] !== 0)
        $fatal(1, "[REQ_STOP_BITS] two_stop_mode: No error expected for 2 stop bits");
    
    // [REQ_STOP_BITS] first_stop_state
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 1;
    ParEn = 0;
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    // Send 8 data bits
    for (integer i = 0; i < 8; i++) begin
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
    end
    if (RxStop !== 1)
        $fatal(1, "[REQ_STOP_BITS] first_stop_state: Not in stop state");
    
    // [REQ_STOP_BITS] second_stop_state
    RxD = 1;
    repeat (16) @(posedge Clk);
    #1;
    if (RxStop !== 1)
        $fatal(1, "[REQ_STOP_BITS] second_stop_state: Should still be in stop state");
    
    // [REQ_STOP_BITS] valid_stop
    RxD = 1;
    repeat (16) @(posedge Clk);
    #1;
    if (WE_RHR !== 1)
        $fatal(1, "[REQ_STOP_BITS] valid_stop: Valid stop bits should assert WE_RHR");
    
    // [REQ_STOP_BITS] invalid_stop
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    for (integer i = 0; i < 8; i++) begin
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
    end
    RxD = 0; // Invalid stop bit
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 1)
        $fatal(1, "[REQ_STOP_BITS] invalid_stop: Error expected for invalid stop bit");
end
endtask

// Task: Check error recovery
task check_error_recovery;
begin
    // [REQ_ERROR_RECOVERY] error_state
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'h55, 2'b01, 1, 2'b00, 8, 1); // Parity error
    #1;
    if (RxError !== 1)
        $fatal(1, "[REQ_ERROR_RECOVERY] error_state: Error state not entered");
    
    // [REQ_ERROR_RECOVERY] error_output
    if (RD[8] !== 1)
        $fatal(1, "[REQ_ERROR_RECOVERY] error_output: Error bit not set in output");
    
    // [REQ_ERROR_RECOVERY] waiting_state
    RxD = 1;
    repeat (32) @(posedge Clk);
    #1;
    if (RxWait !== 1)
        $fatal(1, "[REQ_ERROR_RECOVERY] waiting_state: Should return to waiting state");
end
endtask

// Task: Check receive output
task check_receive_output;
begin
    // [REQ_RECEIVE_OUTPUT] output_enabled
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h55, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (WE_RHR !== 1)
        $fatal(1, "[REQ_RECEIVE_OUTPUT] output_enabled: WE_RHR not asserted");
    
    // [REQ_RECEIVE_OUTPUT] output_disabled
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    RxD = 1;
    repeat (20) @(posedge Clk);
    #1;
    if (WE_RHR !== 0)
        $fatal(1, "[REQ_RECEIVE_OUTPUT] output_disabled: WE_RHR should be 0 when idle");
    
    // [REQ_RECEIVE_OUTPUT] valid_output_zero
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h00, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[7:0] !== 8'h00 || RD[8] !== 0)
        $fatal(1, "[REQ_RECEIVE_OUTPUT] valid_output_zero: Zero data output incorrect");
    
    // [REQ_RECEIVE_OUTPUT] valid_output_nonzero
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'hA5, 2'b01, 0, 2'b00, 8, 0);
    #1;
    if (RD[7:0] !== 8'hA5 || RD[8] !== 0)
        $fatal(1, "[REQ_RECEIVE_OUTPUT] valid_output_nonzero: Non-zero data output incorrect");
    
    // [REQ_RECEIVE_OUTPUT] error_output_enabled
    reset_dut;
    CE_16x = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    send_frame(8'h55, 2'b01, 1, 2'b00, 8, 1);
    #1;
    if (WE_RHR !== 1 || RD[8] !== 1)
        $fatal(1, "[REQ_RECEIVE_OUTPUT] error_output_enabled: Error output not enabled");
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 1;
    CE_16x = 0;
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    
    // Wait for reset
    #10;
    
    // Run all checks
    check_reset;
    check_timing;
    check_start_detection;
    check_data_reception;
    check_parity;
    check_stop_bits;
    check_error_recovery;
    check_receive_output;
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "Simulation timeout");
end

endmodule
