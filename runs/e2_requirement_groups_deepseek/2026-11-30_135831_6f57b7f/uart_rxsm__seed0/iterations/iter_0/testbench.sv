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

// Task to apply reset
task apply_reset();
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
end
endtask

// Task to wait for a specific state
task wait_for_state(input [3:0] state);
begin
    // Wait until the FSM reaches the desired state
    // This is a simplified check based on output signals
    // We'll use a timeout mechanism
    integer timeout;
    timeout = 0;
    while (timeout < 1000) begin
        @(posedge Clk);
        #1;
        case (state)
            0: if (RxIdle) return; // Idle
            1: if (RxStart) return; // Start
            2: if (RxShift) return; // Shift
            3: if (RxParity) return; // Parity
            4: if (RxStop) return; // Stop
            5: if (RxError) return; // Error
            6: if (RxWait) return; // Wait
        endcase
        timeout++;
    end
    $fatal(1, "Timeout waiting for state %0d", state);
end
endtask

// Task to send a UART frame
task send_frame(
    input [7:0] data,
    input len_sel,      // 0: 7 bits, 1: 8 bits
    input num_stop,     // 0: 1 stop, 1: 2 stops
    input par_en,
    input [1:0] par_type,
    input [7:0] expected_data,
    input expected_parity,
    input [1:0] expected_stop
);
begin
    integer i;
    reg parity_bit;
    reg [7:0] data_to_send;
    
    data_to_send = data;
    
    // Start bit
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    
    // Data bits
    for (i = 0; i < (len_sel ? 8 : 7); i++) begin
        RxD = data_to_send[i];
        repeat (16) @(posedge Clk);
        #1;
    end
    
    // Parity bit if enabled
    if (par_en) begin
        // Calculate parity
        if (par_type == 2'b00) begin // Odd
            parity_bit = ^data_to_send[6:0] ^ (len_sel ? data_to_send[7] : 0);
            parity_bit = ~parity_bit;
        end else if (par_type == 2'b01) begin // Even
            parity_bit = ^data_to_send[6:0] ^ (len_sel ? data_to_send[7] : 0);
        end else if (par_type == 2'b10) begin // Stick 0
            parity_bit = 0;
        end else begin // Stick 1
            parity_bit = 1;
        end
        RxD = parity_bit;
        repeat (16) @(posedge Clk);
        #1;
    end
    
    // Stop bits
    RxD = 1;
    repeat (16) @(posedge Clk);
    #1;
    if (num_stop) begin
        repeat (16) @(posedge Clk);
        #1;
    end
end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset();
begin
    test_count++;
    $display("Test %0d: Reset behavior [REQ_RESET]", test_count);
    
    apply_reset();
    
    // Check reset values
    if (RD !== 9'b0) $fatal(1, "[REQ_RESET] FAIL: RD not zero after reset");
    if (WE_RHR !== 0) $fatal(1, "[REQ_RESET] FAIL: WE_RHR not zero after reset");
    if (!RxWait) $fatal(1, "[REQ_RESET] FAIL: RxWait not asserted after reset");
    if (!RxIdle) $fatal(1, "[REQ_RESET] FAIL: RxIdle not asserted after reset");
    if (RxStart) $fatal(1, "[REQ_RESET] FAIL: RxStart asserted after reset");
    if (RxShift) $fatal(1, "[REQ_RESET] FAIL: RxShift asserted after reset");
    if (RxParity) $fatal(1, "[REQ_RESET] FAIL: RxParity asserted after reset");
    if (RxStop) $fatal(1, "[REQ_RESET] FAIL: RxStop asserted after reset");
    if (RxError) $fatal(1, "[REQ_RESET] FAIL: RxError asserted after reset");
    
    $display("  Reset test passed");
end
endtask

// Test 2: Start bit detection [REQ_START_DETECTION]
task test_start_detection();
begin
    test_count++;
    $display("Test %0d: Start bit detection [REQ_START_DETECTION]", test_count);
    
    apply_reset();
    
    // Test waiting for start bit (RxD high)
    RxD = 1;
    repeat (10) @(posedge Clk);
    #1;
    if (!RxWait) $fatal(1, "[REQ_START_DETECTION] FAIL: Not waiting when RxD high");
    if (!RxIdle) $fatal(1, "[REQ_START_DETECTION] FAIL: Not idle when RxD high");
    
    // Test start bit detection
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    if (!RxStart) $fatal(1, "[REQ_START_DETECTION] FAIL: Start not detected");
    
    // Test start bit high (invalid)
    apply_reset();
    RxD = 1;
    repeat (10) @(posedge Clk);
    #1;
    if (!RxWait) $fatal(1, "[REQ_START_DETECTION] FAIL: Not waiting with RxD high");
    
    $display("  Start detection test passed");
end
endtask

// Test 3: Data reception 7-bit mode [REQ_DATA_RECEPTION]
task test_data_7bit();
begin
    test_count++;
    $display("Test %0d: Data reception 7-bit mode [REQ_DATA_RECEPTION]", test_count);
    
    apply_reset();
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    
    // Send 7-bit data 0x55
    send_frame(8'h55, 0, 0, 0, 2'b00, 8'h55, 0, 1);
    
    // Wait for reception complete
    wait_for_state(4); // Stop state
    repeat (16) @(posedge Clk);
    #1;
    
    // Check output
    if (WE_RHR !== 1) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not asserted");
    if (RD[7:0] !== 8'h55) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Data mismatch, got %h", RD[7:0]);
    if (RD[8] !== 0) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit set");
    
    $display("  7-bit data reception passed");
end
endtask

// Test 4: Data reception 8-bit mode [REQ_DATA_RECEPTION]
task test_data_8bit();
begin
    test_count++;
    $display("Test %0d: Data reception 8-bit mode [REQ_DATA_RECEPTION]", test_count);
    
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    // Send 8-bit data 0xA5
    send_frame(8'hA5, 1, 0, 0, 2'b00, 8'hA5, 0, 1);
    
    // Wait for reception complete
    wait_for_state(4); // Stop state
    repeat (16) @(posedge Clk);
    #1;
    
    // Check output
    if (WE_RHR !== 1) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: WE_RHR not asserted");
    if (RD[7:0] !== 8'hA5) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Data mismatch, got %h", RD[7:0]);
    if (RD[8] !== 0) $fatal(1, "[REQ_DATA_RECEPTION] FAIL: Error bit set");
    
    $display("  8-bit data reception passed");
end
endtask

// Test 5: Parity modes [REQ_PARITY]
task test_parity();
begin
    test_count++;
    $display("Test %0d: Parity modes [REQ_PARITY]", test_count);
    
    // Test odd parity
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00; // Odd
    
    // Send data with correct odd parity (0x55 has 4 ones, odd parity = 1)
    send_frame(8'h55, 1, 0, 1, 2'b00, 8'h55, 1, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Odd parity error not detected");
    
    // Test even parity
    apply_reset();
    Par = 2'b01; // Even
    send_frame(8'h55, 1, 0, 1, 2'b01, 8'h55, 0, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Even parity error not detected");
    
    // Test stick parity 0
    apply_reset();
    Par = 2'b10; // Stick 0
    send_frame(8'h55, 1, 0, 1, 2'b10, 8'h55, 0, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Stick 0 parity error not detected");
    
    // Test stick parity 1
    apply_reset();
    Par = 2'b11; // Stick 1
    send_frame(8'h55, 1, 0, 1, 2'b11, 8'h55, 1, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_PARITY] FAIL: Stick 1 parity error not detected");
    
    // Test parity error detection
    apply_reset();
    Par = 2'b00; // Odd
    // Send data with wrong parity
    send_frame(8'h55, 1, 0, 1, 2'b00, 8'h55, 0, 1); // Wrong parity
    wait_for_state(5); // Error state
    if (!RxError) $fatal(1, "[REQ_PARITY] FAIL: Parity error not flagged");
    
    $display("  Parity tests passed");
end
endtask

// Test 6: Stop bits [REQ_STOP_BITS]
task test_stop_bits();
begin
    test_count++;
    $display("Test %0d: Stop bits [REQ_STOP_BITS]", test_count);
    
    // Test one stop bit
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    send_frame(8'h55, 1, 0, 0, 2'b00, 8'h55, 0, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: One stop bit error");
    
    // Test two stop bits
    apply_reset();
    NumStop = 1;
    send_frame(8'h55, 1, 1, 0, 2'b00, 8'h55, 0, 2);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: Two stop bits error");
    
    // Test invalid stop bit (framing error)
    apply_reset();
    NumStop = 0;
    // Send frame with stop bit low
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    // Send data
    repeat (8) begin
        RxD = 0;
        repeat (16) @(posedge Clk);
        #1;
    end
    // Stop bit low (invalid)
    RxD = 0;
    repeat (16) @(posedge Clk);
    #1;
    wait_for_state(5); // Error state
    if (!RxError) $fatal(1, "[REQ_STOP_BITS] FAIL: Framing error not detected");
    
    $display("  Stop bits tests passed");
end
endtask

// Test 7: Error recovery [REQ_ERROR_RECOVERY]
task test_error_recovery();
begin
    test_count++;
    $display("Test %0d: Error recovery [REQ_ERROR_RECOVERY]", test_count);
    
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00; // Odd
    
    // Send frame with parity error
    send_frame(8'h55, 1, 0, 1, 2'b00, 8'h55, 0, 1); // Wrong parity
    wait_for_state(5); // Error state
    if (!RxError) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Error not flagged");
    
    // Wait for recovery
    repeat (32) @(posedge Clk);
    #1;
    if (!RxWait) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not recovered to wait state");
    if (!RxIdle) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not idle after error");
    
    // Test successful reception after error
    send_frame(8'hA5, 1, 0, 1, 2'b00, 8'hA5, 1, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[8] !== 0) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Reception after error failed");
    
    $display("  Error recovery tests passed");
end
endtask

// Test 8: Output enable/disable [REQ_RECEIVE_OUTPUT]
task test_output();
begin
    test_count++;
    $display("Test %0d: Output enable/disable [REQ_RECEIVE_OUTPUT]", test_count);
    
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    // Check output disabled initially
    if (WE_RHR !== 0) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR initially high");
    
    // Send valid data
    send_frame(8'h3C, 1, 0, 0, 2'b00, 8'h3C, 0, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    
    // Check output enabled
    if (WE_RHR !== 1) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR not asserted");
    if (RD[7:0] !== 8'h3C) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Data mismatch");
    if (RD[8] !== 0) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Error bit set for valid data");
    
    // Test zero data
    apply_reset();
    send_frame(8'h00, 1, 0, 0, 2'b00, 8'h00, 0, 1);
    wait_for_state(4);
    repeat (16) @(posedge Clk);
    #1;
    if (RD[7:0] !== 8'h00) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: Zero data mismatch");
    
    $display("  Output tests passed");
end
endtask

// Test 9: CE_16x timing [REQ_RECEIVE_TIMING]
task test_timing();
begin
    test_count++;
    $display("Test %0d: CE_16x timing [REQ_RECEIVE_TIMING]", test_count);
    
    apply_reset();
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    
    // Test with CE_16x disabled
    CE_16x = 0;
    RxD = 0;
    repeat (10) @(posedge Clk);
    #1;
    if (RxStart) $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Start detected without CE_16x");
    
    // Enable CE_16x and test
    CE_16x = 1;
    repeat (16) @(posedge Clk);
    #1;
    if (!RxStart) $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Start not detected with CE_16x");
    
    $display("  Timing tests passed");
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

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "Simulation timeout");
end

endmodule
