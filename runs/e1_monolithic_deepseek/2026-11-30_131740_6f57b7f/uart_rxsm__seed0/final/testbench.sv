`timescale 1ns/1ps

module tb_UART_RXSM;

// DUT signals
reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
reg [1:0] Par;
wire [8:0] RD;
wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

// Testbench control
integer test_num = 0;
reg [7:0] tx_data;
reg [7:0] expected_rx_data;
reg expected_we;
reg expected_error;
integer ce_counter;

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// CE_16x generation - pulse every 16 clock cycles
always @(posedge Clk or posedge Rst) begin
    if (Rst) begin
        ce_counter <= 0;
        CE_16x <= 0;
    end else begin
        if (ce_counter == 15) begin
            ce_counter <= 0;
            CE_16x <= 1;
        end else begin
            ce_counter <= ce_counter + 1;
            CE_16x <= 0;
        end
    end
end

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

// Task to send a UART frame with proper CE_16x timing
task send_frame;
    input [7:0] data;
    input [1:0] parity_type;
    input parity_enable;
    input data_len; // 0=7bit, 1=8bit
    input stop_bits; // 0=1 stop, 1=2 stop
    input force_parity_error;
    input force_frame_error;
    integer i;
    integer ce_count;
    reg parity_calc;
    reg [7:0] actual_data;
begin
    // Wait for idle
    @(posedge Clk);
    while (!RxIdle) @(posedge Clk);
    
    // Start bit - drive on negedge, hold for 16 CE_16x cycles
    @(negedge Clk);
    RxD = 0;
    ce_count = 0;
    while (ce_count < 16) begin
        @(posedge Clk);
        if (CE_16x) ce_count = ce_count + 1;
    end
    
    // Data bits (LSB first) - drive on negedge, hold for 16 CE_16x cycles
    actual_data = data_len ? data : (data & 7'h7F);
    for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
        @(negedge Clk);
        RxD = actual_data[i];
        ce_count = 0;
        while (ce_count < 16) begin
            @(posedge Clk);
            if (CE_16x) ce_count = ce_count + 1;
        end
    end
    
    // Parity bit if enabled
    if (parity_enable) begin
        // Calculate expected parity
        parity_calc = ^actual_data;
        if (parity_type == 2'b00) // Odd
            parity_calc = ~parity_calc;
        else if (parity_type == 2'b01) // Even
            parity_calc = parity_calc;
        else if (parity_type == 2'b10) // Stick 0
            parity_calc = 0;
        else // Stick 1
            parity_calc = 1;
        
        if (force_parity_error)
            parity_calc = ~parity_calc;
        
        @(negedge Clk);
        RxD = parity_calc;
        ce_count = 0;
        while (ce_count < 16) begin
            @(posedge Clk);
            if (CE_16x) ce_count = ce_count + 1;
        end
    end
    
    // First stop bit
    @(negedge Clk);
    if (force_frame_error)
        RxD = 0;
    else
        RxD = 1;
    ce_count = 0;
    while (ce_count < 16) begin
        @(posedge Clk);
        if (CE_16x) ce_count = ce_count + 1;
    end
    
    // Second stop bit if configured
    if (stop_bits) begin
        @(negedge Clk);
        RxD = 1;
        ce_count = 0;
        while (ce_count < 16) begin
            @(posedge Clk);
            if (CE_16x) ce_count = ce_count + 1;
        end
    end
    
    // Return to idle
    @(negedge Clk);
    RxD = 1;
    ce_count = 0;
    while (ce_count < 16) begin
        @(posedge Clk);
        if (CE_16x) ce_count = ce_count + 1;
    end
end
endtask

// Task to check outputs after frame
task check_outputs;
    input [7:0] expected_data;
    input expected_we;
    input expected_error;
    integer timeout;
    reg we_seen;
    reg error_seen;
    reg [7:0] captured_data;
begin
    timeout = 0;
    we_seen = 0;
    error_seen = 0;
    captured_data = 8'h00;
    
    // Wait for WE_RHR or error with timeout
    while (timeout < 200) begin
        @(negedge Clk); // Sample on negedge to avoid race
        if (WE_RHR) begin
            we_seen = 1;
            captured_data = RD[7:0];
        end
        if (RxError) error_seen = 1;
        if (we_seen || error_seen) break;
        timeout = timeout + 1;
    end
    
    if (timeout >= 200) begin
        $fatal(1, "FAIL: Timeout waiting for frame completion");
    end
    
    if (expected_error) begin
        if (!error_seen) begin
            $fatal(1, "FAIL: Expected error not detected");
        end
    end else begin
        if (error_seen) begin
            $fatal(1, "FAIL: Unexpected error detected");
        end
        if (!we_seen) begin
            $fatal(1, "FAIL: WE_RHR not asserted");
        end
        if (we_seen && (captured_data !== expected_data)) begin
            $fatal(1, "FAIL: Data mismatch. Expected %02h, got %02h", expected_data, captured_data);
        end
    end
end
endtask

// Test 1: Reset state
task test_reset;
begin
    test_num = test_num + 1;
    $display("Test %0d: Reset state", test_num);
    
    Rst = 1;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    
    repeat(2) @(posedge Clk);
    Rst = 0;
    // Allow FSM to settle after reset deassertion
    repeat(5) @(posedge Clk);
    
    if (!RxIdle) $fatal(1, "FAIL: Not idle after reset");
    if (!RxWait) $fatal(1, "FAIL: Not waiting after reset");
    if (RxStart || RxShift || RxParity || RxStop || RxError) 
        $fatal(1, "FAIL: Unexpected state after reset");
    if (WE_RHR) $fatal(1, "FAIL: WE_RHR should be 0 after reset");
end
endtask

// Test 2: 8-bit data, no parity, 1 stop bit
task test_8bit_no_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 8-bit data, no parity, 1 stop", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    tx_data = 8'hA5;
    send_frame(tx_data, 2'b00, 0, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 3: 7-bit data, no parity, 1 stop bit
task test_7bit_no_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 7-bit data, no parity, 1 stop", test_num);
    
    Len = 0;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    tx_data = 8'h55; // 7-bit value
    send_frame(tx_data, 2'b00, 0, 0, 0, 0, 0);
    check_outputs(tx_data & 7'h7F, 1, 0);
end
endtask

// Test 4: 8-bit data, even parity, 1 stop bit
task test_8bit_even_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 8-bit data, even parity, 1 stop", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b01;
    
    tx_data = 8'h3C;
    send_frame(tx_data, 2'b01, 1, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 5: 8-bit data, odd parity, 1 stop bit
task test_8bit_odd_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 8-bit data, odd parity, 1 stop", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b00;
    
    tx_data = 8'h5A;
    send_frame(tx_data, 2'b00, 1, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 6: 8-bit data, stick parity 0, 1 stop bit
task test_8bit_stick0_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 8-bit data, stick 0 parity, 1 stop", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b10;
    
    tx_data = 8'hA5;
    send_frame(tx_data, 2'b10, 1, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 7: 8-bit data, stick parity 1, 1 stop bit
task test_8bit_stick1_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 8-bit data, stick 1 parity, 1 stop", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b11;
    
    tx_data = 8'hA5;
    send_frame(tx_data, 2'b11, 1, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 8: 8-bit data, no parity, 2 stop bits
task test_8bit_2stop;
begin
    test_num = test_num + 1;
    $display("Test %0d: 8-bit data, no parity, 2 stop", test_num);
    
    Len = 1;
    NumStop = 1;
    ParEn = 0;
    Par = 2'b00;
    
    tx_data = 8'h0F;
    send_frame(tx_data, 2'b00, 0, 1, 1, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 9: Parity error detection
task test_parity_error;
begin
    test_num = test_num + 1;
    $display("Test %0d: Parity error detection", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b01; // Even parity
    
    tx_data = 8'hA5;
    send_frame(tx_data, 2'b01, 1, 1, 0, 1, 0); // Force parity error
    check_outputs(8'h00, 0, 1);
end
endtask

// Test 10: Frame error detection
task test_frame_error;
begin
    test_num = test_num + 1;
    $display("Test %0d: Frame error detection", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    tx_data = 8'hA5;
    send_frame(tx_data, 2'b00, 0, 1, 0, 0, 1); // Force frame error
    check_outputs(8'h00, 0, 1);
end
endtask

// Test 11: 7-bit data with parity
task test_7bit_parity;
begin
    test_num = test_num + 1;
    $display("Test %0d: 7-bit data with parity", test_num);
    
    Len = 0;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b01; // Even parity
    
    tx_data = 8'h2A;
    send_frame(tx_data, 2'b01, 1, 0, 0, 0, 0);
    check_outputs(tx_data & 7'h7F, 1, 0);
end
endtask

// Test 12: State signal verification
task test_state_signals;
begin
    test_num = test_num + 1;
    $display("Test %0d: State signal verification", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    // Start bit detection
    RxD = 1;
    @(posedge Clk);
    @(negedge Clk);
    RxD = 0;
    repeat(8) @(posedge Clk);
    if (!RxStart) $fatal(1, "FAIL: RxStart not asserted during start bit");
    
    // Data shifting
    repeat(16) @(posedge Clk);
    if (!RxShift) $fatal(1, "FAIL: RxShift not asserted during data");
    
    // Complete frame
    repeat(16*8) @(posedge Clk);
    @(negedge Clk);
    RxD = 1;
    repeat(16) @(posedge Clk);
    
    // Check idle
    if (!RxIdle) $fatal(1, "FAIL: Not idle after frame");
end
endtask

// Test 13: Back-to-back frames
task test_back_to_back;
begin
    test_num = test_num + 1;
    $display("Test %0d: Back-to-back frames", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    // First frame
    tx_data = 8'h11;
    send_frame(tx_data, 2'b00, 0, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
    
    // Second frame immediately
    tx_data = 8'h22;
    send_frame(tx_data, 2'b00, 0, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 14: CE_16x gating
task test_ce_gating;
begin
    test_num = test_num + 1;
    $display("Test %0d: CE_16x gating", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    
    // Disable CE_16x by holding reset
    Rst = 1;
    repeat(10) @(posedge Clk);
    Rst = 0;
    
    // Send frame
    tx_data = 8'h33;
    send_frame(tx_data, 2'b00, 0, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Test 15: Error recovery
task test_error_recovery;
begin
    test_num = test_num + 1;
    $display("Test %0d: Error recovery", test_num);
    
    Len = 1;
    NumStop = 0;
    ParEn = 1;
    Par = 2'b01;
    
    // Frame with parity error
    tx_data = 8'hA5;
    send_frame(tx_data, 2'b01, 1, 1, 0, 1, 0);
    check_outputs(8'h00, 0, 1);
    
    // Wait for recovery
    repeat(32) @(posedge Clk);
    
    // Valid frame after error
    tx_data = 8'h5A;
    send_frame(tx_data, 2'b01, 1, 1, 0, 0, 0);
    check_outputs(tx_data, 1, 0);
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    Len = 1;
    NumStop = 0;
    ParEn = 0;
    Par = 2'b00;
    RxD = 1;
    
    // Run tests
    test_reset();
    test_8bit_no_parity();
    test_7bit_no_parity();
    test_8bit_even_parity();
    test_8bit_odd_parity();
    test_8bit_stick0_parity();
    test_8bit_stick1_parity();
    test_8bit_2stop();
    test_parity_error();
    test_frame_error();
    test_7bit_parity();
    test_state_signals();
    test_back_to_back();
    test_ce_gating();
    test_error_recovery();
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
