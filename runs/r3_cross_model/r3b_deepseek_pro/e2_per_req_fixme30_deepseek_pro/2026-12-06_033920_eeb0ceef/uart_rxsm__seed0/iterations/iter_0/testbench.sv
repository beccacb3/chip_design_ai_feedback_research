`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE_16x;
    logic        Len;
    logic        NumStop;
    logic        ParEn;
    logic [1:0]  Par;
    logic        RxD;
    logic [8:0]  RD;
    logic        WE_RHR;
    logic        RxWait;
    logic        RxIdle;
    logic        RxStart;
    logic        RxShift;
    logic        RxParity;
    logic        RxStop;
    logic        RxError;

    // Instantiate DUT
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: 50% duty cycle, period 10 time units
    always #5 Clk = ~Clk;

    // Task to apply reset and check initial state
    task automatic check_reset_asserted();
        // Apply reset
        Rst    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;  // idle line

        // Wait a few clock cycles with reset active
        repeat(5) @(posedge Clk);

        // Check outputs during reset
        if (RD !== 9'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not zero during reset. Got %h", RD); end
        end
        if (WE_RHR !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero during reset. Got %b", WE_RHR); end
        end
        // RxIdle should be 1 during reset (idle state)
        if (RxIdle !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxIdle not 1 during reset. Got %b", RxIdle); end
        end
        // RxWait should be 0 during reset (not waiting, in idle)
        if (RxWait !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxWait not 0 during reset. Got %b", RxWait); end
        end
        // Other state outputs should be 0
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 during reset. Got %b", RxStart); end
        end
        if (RxShift !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 during reset. Got %b", RxShift); end
        end
        if (RxParity !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 during reset. Got %b", RxParity); end
        end
        if (RxStop !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 during reset. Got %b", RxStop); end
        end
        if (RxError !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError not 0 during reset. Got %b", RxError); end
        end
    endtask

    // Task to check state after reset release
    task automatic check_reset_released();
        // Release reset
        Rst = 1'b0;
        // Wait a few clock cycles for state to settle
        repeat(5) @(posedge Clk);

        // After reset release, should be in idle/wait state
        // RD and WE_RHR should remain 0
        if (RD !== 9'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not zero after reset release. Got %h", RD); end
        end
        if (WE_RHR !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not zero after reset release. Got %b", WE_RHR); end
        end
        // Should be in idle state (RxIdle=1) or waiting for start (RxWait=1)
        // According to spec, RxIdle indicates idle, RxWait indicates waiting for start bit.
        // After reset, the receiver should be idle and then transition to waiting.
        // We check that at least one of these is true and no other state is active.
        if (!(RxIdle || RxWait)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Neither RxIdle nor RxWait active after reset release. RxIdle=%b RxWait=%b", RxIdle, RxWait); end
        end
        if (RxStart !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStart not 0 after reset release. Got %b", RxStart); end
        end
        if (RxShift !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxShift not 0 after reset release. Got %b", RxShift); end
        end
        if (RxParity !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxParity not 0 after reset release. Got %b", RxParity); end
        end
        if (RxStop !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxStop not 0 after reset release. Got %b", RxStop); end
        end
        if (RxError !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RxError not 0 after reset release. Got %b", RxError); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Initialize inputs to known values
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;

        // Wait a few clock cycles before starting tests
        repeat(2) @(posedge Clk);

        // Test 1: Reset asserted
        $display("Running check_reset_asserted...");
        check_reset_asserted();

        // Test 2: Reset released
        $display("Running check_reset_released...");
        check_reset_released();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;
    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // DUT instantiation
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: period = 10 time units
    always #5 Clk = ~Clk;

    // Task: apply reset
    task automatic apply_reset();
        Rst    = 1'b1;
        RxD    = 1'b1;  // idle line high
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: drive a CE_16x pulse (one clock cycle wide)
    task automatic pulse_ce();
        @(negedge Clk);
        CE_16x = 1'b1;
        @(negedge Clk);
        CE_16x = 1'b0;
    endtask

    // Task: wait for N CE_16x pulses
    task automatic wait_ce_pulses(int n);
        for (int i = 0; i < n; i++) begin
            pulse_ce();
        end
    endtask

    // Task: check state outputs against expected values
    task automatic check_state(
        input string scenario,
        input logic exp_wait,
        input logic exp_idle,
        input logic exp_start,
        input logic exp_shift,
        input logic exp_parity,
        input logic exp_stop,
        input logic exp_error
    );
        @(negedge Clk); // sample after posedge where state updates
        if (RxWait   !== exp_wait)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxWait expected %b, got %b",   scenario, exp_wait,   RxWait); end
        if (RxIdle   !== exp_idle)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxIdle expected %b, got %b",   scenario, exp_idle,   RxIdle); end
        if (RxStart  !== exp_start)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStart expected %b, got %b",  scenario, exp_start,  RxStart); end
        if (RxShift  !== exp_shift)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxShift expected %b, got %b",  scenario, exp_shift,  RxShift); end
        if (RxParity !== exp_parity) begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxParity expected %b, got %b", scenario, exp_parity, RxParity); end
        if (RxStop   !== exp_stop)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxStop expected %b, got %b",   scenario, exp_stop,   RxStop); end
        if (RxError  !== exp_error)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %s: RxError expected %b, got %b",  scenario, exp_error,  RxError); end
    endtask

    // --------------------------------------------------------
    // Test scenarios
    // --------------------------------------------------------
    initial begin
        Clk = 1'b0;
        apply_reset();

        // After reset, should be in WAIT state (idle, waiting for start)
        check_state("after_reset", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Scenario: waiting_high
        // Description: While RxD remains high and CE_16x pulses occur,
        // the receiver stays in WAIT state.
        // --------------------------------------------------------
        RxD = 1'b1;
        repeat(10) begin
            pulse_ce();
            check_state("waiting_high", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // --------------------------------------------------------
        // Scenario: idle_low
        // Description: A low on RxD without CE_16x should not trigger
        // start detection. The state machine only samples on CE_16x.
        // --------------------------------------------------------
        RxD = 1'b0;
        // No CE_16x pulse, just clock edges
        repeat(5) @(posedge Clk);
        check_state("idle_low_no_ce", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Return RxD high
        RxD = 1'b1;
        pulse_ce();
        check_state("idle_low_return_high", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Scenario: start_low
        // Description: When RxD is low and a CE_16x pulse occurs,
        // the receiver should detect the start bit and transition
        // to START state.
        // --------------------------------------------------------
        RxD = 1'b0;
        pulse_ce(); // This should trigger start detection
        // After detection, state should be START (not WAIT, not IDLE)
        check_state("start_low", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Scenario: start_high
        // Description: After detecting a start bit (low), if RxD
        // returns high before the start bit is validated (mid-bit
        // sampling), the receiver should treat it as a false start
        // and return to WAIT state.
        //
        // To test this, we need to let the state machine advance
        // through the start validation phase. The typical UART
        // receiver samples at the middle of the bit period.
        // With 16x oversampling, after detecting the falling edge,
        // it waits 8 CE_16x pulses to sample the start bit again.
        // If RxD is high at that sample, it's a false start.
        // --------------------------------------------------------

        // First, reset to get back to WAIT
        apply_reset();
        check_state("after_reset2", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Drive start bit low
        RxD = 1'b0;
        pulse_ce(); // detect falling edge -> START state
        check_state("start_low2", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Now drive RxD high before the mid-bit sample
        RxD = 1'b1;
        // Wait for 7 more CE_16x pulses (total 8 from start detection)
        // The 8th pulse is the mid-bit sample
        wait_ce_pulses(7);
        // The next CE_16x pulse will sample the start bit (now high)
        pulse_ce();
        // This should be detected as a false start, returning to WAIT
        check_state("start_high_false_start", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Verify we can detect a real start afterwards
        RxD = 1'b0;
        pulse_ce();
        check_state("start_low_after_false", 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // All checks passed
        // --------------------------------------------------------
        $display("PASS: [REQ_START_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;
    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // Instantiate DUT
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: period 10 time units
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate CE_16x as a pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            ce_counter <= 4'd0;
            CE_16x     <= 1'b0;
        end else begin
            if (ce_counter == 4'd15) begin
                ce_counter <= 4'd0;
                CE_16x     <= 1'b1;
            end else begin
                ce_counter <= ce_counter + 1;
                CE_16x     <= 1'b0;
            end
        end
    end

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to wait for a specific number of CE_16x pulses
    task automatic wait_ce_pulses(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            @(posedge Clk);
            while (CE_16x !== 1'b1) @(posedge Clk);
        end
    endtask

    // Task to transmit a complete UART frame
    // data_bits: array of bits to transmit (LSB first)
    // parity_bit: parity bit value (ignored if par_en=0)
    // stop_bits: number of stop bits (1 or 2)
    task automatic transmit_frame(
        input logic [7:0] data_bits,
        input logic       parity_bit,
        input int         stop_bits,
        input int         data_len  // 7 or 8
    );
        int i;
        // Start bit
        RxD <= 1'b0;
        wait_ce_pulses(16);

        // Data bits (LSB first)
        for (i = 0; i < data_len; i++) begin
            RxD <= data_bits[i];
            wait_ce_pulses(16);
        end

        // Parity bit if enabled
        if (ParEn) begin
            RxD <= parity_bit;
            wait_ce_pulses(16);
        end

        // Stop bits
        RxD <= 1'b1;
        wait_ce_pulses(16);
        if (stop_bits == 2) begin
            wait_ce_pulses(16);
        end
    endtask

    // Function to calculate expected parity
    function automatic logic calc_parity(
        input logic [7:0] data,
        input int         data_len,
        input logic [1:0] par_type
    );
        logic [7:0] masked_data;
        logic       odd_parity;
        masked_data = data & ((data_len == 7) ? 8'h7F : 8'hFF);
        odd_parity = ^masked_data;
        case (par_type)
            2'b00: calc_parity = ~odd_parity; // odd parity: parity bit makes total odd
            2'b01: calc_parity = odd_parity;  // even parity: parity bit makes total even
            2'b10: calc_parity = 1'b0;        // stick parity 0
            2'b11: calc_parity = 1'b1;        // stick parity 1
            default: calc_parity = 1'b0;
        endcase
    endfunction

    // Task to verify received data
    task automatic check_received_data(
        input logic [7:0] expected_data,
        input int         data_len,
        input logic       expect_error
    );
        logic [8:0] expected_rd;
        // RD[7:0] is data, RD[8] is error bit
        expected_rd = {expect_error, expected_data};
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] RD mismatch. Expected: %b, Got: %b",
                   expected_rd, RD); end
        end
        if (WE_RHR !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR not asserted when data ready"); end
        end
    endtask

    // Test scenario: length_zero (7-bit mode)
    task automatic test_length_zero();
        logic [7:0] test_data;
        logic       parity_val;
        $display("Running test_length_zero (7-bit mode, no parity, 1 stop bit)");
        apply_reset();
        // Configure: 7-bit, 1 stop, no parity
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1; // idle line
        wait_ce_pulses(5);

        // Test with data 0x55 (7-bit: 1010101)
        test_data = 8'h55;
        transmit_frame(test_data, 1'b0, 1, 7);
        // Wait for WE_RHR
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data & 8'h7F, 7, 1'b0);
        $display("  test_length_zero: data 0x55 passed");

        // Test with data 0x00
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h00;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data & 8'h7F, 7, 1'b0);
        $display("  test_length_zero: data 0x00 passed");

        // Test with data 0x7F (all ones in 7-bit)
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h7F;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data & 8'h7F, 7, 1'b0);
        $display("  test_length_zero: data 0x7F passed");
    endtask

    // Test scenario: length_one (8-bit mode)
    task automatic test_length_one();
        logic [7:0] test_data;
        $display("Running test_length_one (8-bit mode, no parity, 1 stop bit)");
        apply_reset();
        // Configure: 8-bit, 1 stop, no parity
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);

        // Test with data 0xAA
        test_data = 8'hAA;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_length_one: data 0xAA passed");

        // Test with data 0x00
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h00;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_length_one: data 0x00 passed");

        // Test with data 0xFF
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'hFF;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_length_one: data 0xFF passed");
    endtask

    // Test scenario: receive_zero (all zeros)
    task automatic test_receive_zero();
        logic [7:0] test_data;
        $display("Running test_receive_zero (all zeros, 8-bit, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h00;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_receive_zero passed");
    endtask

    // Test scenario: receive_one (all ones)
    task automatic test_receive_one();
        logic [7:0] test_data;
        $display("Running test_receive_one (all ones, 8-bit, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'hFF;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_receive_one passed");
    endtask

    // Test scenario: last_bit_seven (7-bit mode, MSB=1)
    task automatic test_last_bit_seven();
        logic [7:0] test_data;
        $display("Running test_last_bit_seven (7-bit, MSB=1, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        // Data with bit 6 set (7-bit MSB)
        test_data = 8'h40; // 0100_0000 -> 7-bit: 100_0000 (MSB=1)
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data & 8'h7F, 7, 1'b0);
        $display("  test_last_bit_seven: data 0x40 passed");

        // Test with 0x7F (all 7 bits set)
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h7F;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data & 8'h7F, 7, 1'b0);
        $display("  test_last_bit_seven: data 0x7F passed");
    endtask

    // Test scenario: last_bit_eight (8-bit mode, MSB=1)
    task automatic test_last_bit_eight();
        logic [7:0] test_data;
        $display("Running test_last_bit_eight (8-bit, MSB=1, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        // Data with bit 7 set (8-bit MSB)
        test_data = 8'h80;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_last_bit_eight: data 0x80 passed");

        // Test with 0xFF
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'hFF;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_last_bit_eight: data 0xFF passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Rst     = 1'b0;
        CE_16x  = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        ce_counter = 4'd0;

        // Apply reset at start
        Rst = 1'b1;
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        // Run all test scenarios
        test_length_zero();
        test_length_one();
        test_receive_zero();
        test_receive_one();
        test_last_bit_seven();
        test_last_bit_eight();

        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;
    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // DUT instantiation
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: period 10 time units
    always #5 Clk = ~Clk;

    // CE_16x generation: one pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(posedge Clk) begin
        CE_16x <= (ce_counter == 4'd15);
    end

    // Task: apply reset
    task apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: wait for a CE_16x pulse (sampling edge)
    task wait_ce();
        do begin
            @(posedge Clk);
        end while (!CE_16x);
    endtask

    // Task: transmit a complete UART frame
    // data: 8-bit data to transmit (LSB first)
    // parity_bit: parity bit value to send (only used if ParEn=1)
    // stop_bits: number of stop bits (1 or 2)
    // inject_parity_error: if 1, flip the parity bit to inject error
    // inject_frame_error: if 1, send wrong stop bit(s) to inject error
    task send_frame(
        input [7:0] data,
        input       parity_bit,
        input [0:0] stop_bits,
        input       inject_parity_error,
        input       inject_frame_error
    );
        integer i;
        reg tx_parity;
        begin
            // Start bit (low)
            RxD <= 1'b0;
            wait_ce();

            // Data bits (LSB first)
            for (i = 0; i < 8; i = i + 1) begin
                RxD <= data[i];
                wait_ce();
            end

            // Parity bit (if enabled)
            if (ParEn) begin
                tx_parity = parity_bit;
                if (inject_parity_error)
                    tx_parity = ~tx_parity;
                RxD <= tx_parity;
                wait_ce();
            end

            // Stop bit(s)
            for (i = 0; i < stop_bits; i = i + 1) begin
                if (inject_frame_error)
                    RxD <= 1'b0;  // wrong stop bit
                else
                    RxD <= 1'b1;  // correct stop bit
                wait_ce();
            end

            // Return to idle (high)
            RxD <= 1'b1;
        end
    endtask

    // Function: compute expected parity
    // Par[1:0]: 00=odd, 01=even, 10=stick 0, 11=stick 1
    function automatic compute_parity(
        input [7:0] data,
        input [1:0] par_mode
    );
        reg parity;
        integer j;
        begin
            parity = 1'b0;
            for (j = 0; j < 8; j = j + 1)
                parity = parity ^ data[j];
            case (par_mode)
                2'b00: compute_parity = ~parity;  // odd
                2'b01: compute_parity = parity;   // even
                2'b10: compute_parity = 1'b0;     // stick 0
                2'b11: compute_parity = 1'b1;     // stick 1
                default: compute_parity = 1'bx;
            endcase
        end
    endfunction

    // Task: check that DUT is in idle/wait state
    task check_idle();
        @(posedge Clk);
        if (RxIdle !== 1'b1 || RxWait !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] DUT not in idle/wait state after reset"); end
    endtask

    // Task: wait for WE_RHR pulse and check received data
    task wait_we_rhr_and_check(
        input [7:0] expected_data,
        input       expected_error
    );
        begin
            // Wait for WE_RHR to go high
            while (!WE_RHR) begin
                @(posedge Clk);
            end
            @(posedge Clk); // let outputs settle
            if (RD[7:0] !== expected_data)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Received data mismatch. Expected 0x%h, got 0x%h",
                       expected_data, RD[7:0]); end
            if (RD[8] !== expected_error)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch. Expected %b, got %b",
                       expected_error, RD[8]); end
            if (RxError !== expected_error)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] RxError output mismatch. Expected %b, got %b",
                       expected_error, RxError); end
            // Wait for WE_RHR to go low
            while (WE_RHR) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task: run a single parity test scenario
    task test_parity_scenario(
        input [7:0] data,
        input [1:0] par_mode,
        input       par_en,
        input       inject_parity_error,
        input       inject_frame_error,
        input       expect_error
    );
        reg expected_parity;
        begin
            // Configure DUT
            Len     <= 1'b1;      // 8 data bits
            NumStop <= 1'b0;      // 1 stop bit
            ParEn   <= par_en;
            Par     <= par_mode;
            @(posedge Clk);

            // Compute expected parity
            expected_parity = compute_parity(data, par_mode);

            // Send frame
            send_frame(data, expected_parity, 1, inject_parity_error, inject_frame_error);

            // Wait for result and check
            wait_we_rhr_and_check(data, expect_error);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b1;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        ce_counter = 4'd0;

        // Apply reset
        apply_reset();
        check_idle();

        // --------------------------------------------------------
        // Test 1: Parity disabled
        // --------------------------------------------------------
        $display("Test 1: Parity disabled");
        test_parity_scenario(8'hA5, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 2: Odd parity mode - no error
        // --------------------------------------------------------
        $display("Test 2: Odd parity mode - no error");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 3: Odd parity mode - parity error
        // --------------------------------------------------------
        $display("Test 3: Odd parity mode - parity error");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 4: Even parity mode - no error
        // --------------------------------------------------------
        $display("Test 4: Even parity mode - no error");
        test_parity_scenario(8'hA5, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 5: Even parity mode - parity error
        // --------------------------------------------------------
        $display("Test 5: Even parity mode - parity error");
        test_parity_scenario(8'hA5, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 6: Stick parity mode 0 - no error
        // --------------------------------------------------------
        $display("Test 6: Stick parity mode 0 - no error");
        test_parity_scenario(8'hA5, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 7: Stick parity mode 0 - parity error
        // --------------------------------------------------------
        $display("Test 7: Stick parity mode 0 - parity error");
        test_parity_scenario(8'hA5, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 8: Stick parity mode 1 - no error
        // --------------------------------------------------------
        $display("Test 8: Stick parity mode 1 - no error");
        test_parity_scenario(8'hA5, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 9: Stick parity mode 1 - parity error
        // --------------------------------------------------------
        $display("Test 9: Stick parity mode 1 - parity error");
        test_parity_scenario(8'hA5, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 10: Frame error with parity enabled (odd mode)
        // --------------------------------------------------------
        $display("Test 10: Frame error with parity enabled (odd mode)");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b0, 1'b1, 1'b1);
        test_parity_scenario(8'h5A, 2'b00, 1'b1, 1'b0, 1'b1, 1'b1);

        // --------------------------------------------------------
        // Test 11: Frame error with parity disabled
        // --------------------------------------------------------
        $display("Test 11: Frame error with parity disabled");
        test_parity_scenario(8'hA5, 2'b00, 1'b0, 1'b0, 1'b1, 1'b1);
        test_parity_scenario(8'h5A, 2'b00, 1'b0, 1'b0, 1'b1, 1'b1);

        // --------------------------------------------------------
        // Test 12: Both parity error and frame error
        // --------------------------------------------------------
        $display("Test 12: Both parity error and frame error");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b1, 1'b1, 1'b1);
        test_parity_scenario(8'h5A, 2'b01, 1'b1, 1'b1, 1'b1, 1'b1);

        // --------------------------------------------------------
        // Test 13: Back-to-back frames with different parity modes
        // --------------------------------------------------------
        $display("Test 13: Back-to-back frames with different parity modes");
        // Send frame with odd parity, no error
        test_parity_scenario(8'h33, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with even parity, no error
        test_parity_scenario(8'h33, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with stick 0, no error
        test_parity_scenario(8'h33, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with stick 1, no error
        test_parity_scenario(8'h33, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with parity disabled
        test_parity_scenario(8'h33, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_PARITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STOP_BITS =====
module tb_REQ_STOP_BITS;
    reg __req_done = 1'b0;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;

    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // DUT instantiation
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate a single-cycle pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            ce_counter <= 4'd0;
            CE_16x     <= 1'b0;
        end else begin
            if (ce_counter == 4'd15) begin
                ce_counter <= 4'd0;
                CE_16x     <= 1'b1;
            end else begin
                ce_counter <= ce_counter + 4'd1;
                CE_16x     <= 1'b0;
            end
        end
    end

    // Task: wait for N CE_16x pulses (baud-rate ticks)
    task automatic wait_ce_pulses(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            while (!CE_16x) @(posedge Clk);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: send a complete UART frame
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_bit: parity bit value (ignored if ParEn=0)
    // stop_bits: number of stop bits (1 or 2)
    task automatic send_frame(
        input [7:0] data_bits,
        input       parity_bit,
        input [1:0] stop_bits,
        input       data_len       // 0: 7 bits, 1: 8 bits
    );
        integer i;
        reg [7:0] bits_to_send;
        integer   num_data_bits;
        begin
            num_data_bits = data_len ? 8 : 7;
            bits_to_send = data_bits;

            // Start bit (low)
            RxD <= 1'b0;
            wait_ce_pulses(16);

            // Data bits (LSB first)
            for (i = 0; i < num_data_bits; i++) begin
                RxD <= bits_to_send[i];
                wait_ce_pulses(16);
            end

            // Parity bit (if enabled)
            if (ParEn) begin
                RxD <= parity_bit;
                wait_ce_pulses(16);
            end

            // Stop bit(s)
            for (i = 0; i < stop_bits; i++) begin
                RxD <= 1'b1;  // valid stop bit is high
                wait_ce_pulses(16);
            end

            // Return to idle (high)
            RxD <= 1'b1;
        end
    endtask

    // Task: send a frame with invalid stop bit (low instead of high)
    task automatic send_frame_invalid_stop(
        input [7:0] data_bits,
        input       parity_bit,
        input [1:0] stop_bits,    // total stop bits to attempt
        input       data_len
    );
        integer i;
        reg [7:0] bits_to_send;
        integer   num_data_bits;
        begin
            num_data_bits = data_len ? 8 : 7;
            bits_to_send = data_bits;

            // Start bit
            RxD <= 1'b0;
            wait_ce_pulses(16);

            // Data bits
            for (i = 0; i < num_data_bits; i++) begin
                RxD <= bits_to_send[i];
                wait_ce_pulses(16);
            end

            // Parity bit
            if (ParEn) begin
                RxD <= parity_bit;
                wait_ce_pulses(16);
            end

            // First stop bit: drive low (invalid)
            RxD <= 1'b0;
            wait_ce_pulses(16);

            // Remaining stop bits (if any): drive high
            for (i = 1; i < stop_bits; i++) begin
                RxD <= 1'b1;
                wait_ce_pulses(16);
            end

            // Return to idle
            RxD <= 1'b1;
        end
    endtask

    // Task: wait until RxIdle is asserted (receiver back to idle)
    task automatic wait_idle();
        integer timeout;
        timeout = 0;
        while (!RxIdle && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] Timeout waiting for RxIdle"); end
        end
    endtask

    // Function: compute expected parity
    function automatic bit compute_parity(
        input [7:0] data,
        input       data_len,
        input [1:0] par_type,
        input       par_en
    );
        reg [7:0] effective_data;
        reg       xor_result;
        integer   i;
        begin
            if (!par_en) begin
                compute_parity = 1'b0;
            end else begin
                effective_data = data_len ? data : {1'b0, data[6:0]};
                xor_result = ^effective_data;
                case (par_type)
                    2'b00: compute_parity = ~xor_result;  // odd parity
                    2'b01: compute_parity = xor_result;   // even parity
                    2'b10: compute_parity = 1'b0;         // stick parity 0
                    2'b11: compute_parity = 1'b1;         // stick parity 1
                    default: compute_parity = 1'b0;
                endcase
            end
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Rst     = 1'b0;
        RxD     = 1'b1;
        Len     = 1'b1;   // 8-bit data
        NumStop = 1'b0;   // 1 stop bit
        ParEn   = 1'b0;   // no parity
        Par     = 2'b00;

        // Apply reset
        apply_reset();

        // Wait for idle state
        wait_idle();

        // =============================================
        // Test 1: one_stop_mode (NumStop=0)
        // =============================================
        $display("Test 1: one_stop_mode (NumStop=0)");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b1;  // 8-bit data

        // Send a valid frame with 1 stop bit
        send_frame(8'hA5, 1'b0, 1, 1'b1);

        // Wait for WE_RHR
        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        // Check that no error occurred
        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: RxError asserted for valid frame"); end
        end
        if (RD[8] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: Error bit in RD[8] is set"); end
        end
        if (RD[7:0] !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: Data mismatch. Expected 0xA5, got 0x%h", RD[7:0]); end
        end

        wait_idle();
        $display("Test 1 PASSED");

        // =============================================
        // Test 2: two_stop_mode (NumStop=1)
        // =============================================
        $display("Test 2: two_stop_mode (NumStop=1)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Send a valid frame with 2 stop bits
        send_frame(8'h3C, 1'b0, 2, 1'b1);

        // Wait for WE_RHR
        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: RxError asserted for valid frame"); end
        end
        if (RD[8] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: Error bit in RD[8] is set"); end
        end
        if (RD[7:0] !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: Data mismatch. Expected 0x3C, got 0x%h", RD[7:0]); end
        end

        wait_idle();
        $display("Test 2 PASSED");

        // =============================================
        // Test 3: first_stop_state (verify RxStop during first stop bit)
        // =============================================
        $display("Test 3: first_stop_state (RxStop asserted during first stop bit)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Send start bit + data bits
        RxD <= 1'b0;  // start bit
        wait_ce_pulses(16);

        // Send 8 data bits (0x55 = alternating pattern)
        for (int i = 0; i < 8; i++) begin
            RxD <= (i % 2 == 0) ? 1'b1 : 1'b0;
            wait_ce_pulses(16);
        end

        // Now we should be in stop bit phase
        // Drive first stop bit high
        RxD <= 1'b1;
        // Wait a few CE pulses to enter stop state
        wait_ce_pulses(2);

        // Check RxStop is asserted
        if (!RxStop) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] first_stop_state: RxStop not asserted during first stop bit"); end
        end

        // Complete the frame
        wait_ce_pulses(14);  // finish first stop bit
        // Second stop bit
        RxD <= 1'b1;
        wait_ce_pulses(16);

        // Wait for WE_RHR
        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] first_stop_state: RxError asserted for valid frame"); end
        end

        wait_idle();
        $display("Test 3 PASSED");

        // =============================================
        // Test 4: second_stop_state (verify RxStop during second stop bit)
        // =============================================
        $display("Test 4: second_stop_state (RxStop asserted during second stop bit)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Send start bit + data bits
        RxD <= 1'b0;
        wait_ce_pulses(16);

        for (int i = 0; i < 8; i++) begin
            RxD <= 1'b0;
            wait_ce_pulses(16);
        end

        // First stop bit
        RxD <= 1'b1;
        wait_ce_pulses(16);

        // Second stop bit - check RxStop is still asserted
        RxD <= 1'b1;
        wait_ce_pulses(2);
        if (!RxStop) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] second_stop_state: RxStop not asserted during second stop bit"); end
        end

        // Complete the frame
        wait_ce_pulses(14);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] second_stop_state: RxError asserted for valid frame"); end
        end

        wait_idle();
        $display("Test 4 PASSED");

        // =============================================
        // Test 5: valid_stop (one stop bit mode, valid stop)
        // =============================================
        $display("Test 5: valid_stop (one stop bit, valid high)");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b0;  // 7-bit data

        send_frame(8'h55, 1'b0, 1, 1'b0);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: RxError asserted for valid stop bit"); end
        end
        if (RD[8] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: Error bit set for valid stop"); end
        end
        // For 7-bit mode, only lower 7 bits are data
        if (RD[6:0] !== 7'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: Data mismatch in 7-bit mode. Expected 0x55, got 0x%h", RD[6:0]); end
        end

        wait_idle();
        $display("Test 5 PASSED");

        // =============================================
        // Test 6: valid_stop (two stop bit mode, both valid)
        // =============================================
        $display("Test 6: valid_stop (two stop bits, both valid)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame(8'hFF, 1'b0, 2, 1'b1);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop (2 stop bits): RxError asserted"); end
        end
        if (RD[8] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop (2 stop bits): Error bit set"); end
        end
        if (RD[7:0] !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop (2 stop bits): Data mismatch"); end
        end

        wait_idle();
        $display("Test 6 PASSED");

        // =============================================
        // Test 7: invalid_stop (one stop bit mode, stop bit low)
        // =============================================
        $display("Test 7: invalid_stop (one stop bit, low)");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame_invalid_stop(8'hAA, 1'b0, 1, 1'b1);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        // Should have RxError asserted
        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (1 stop): RxError not asserted for invalid stop bit"); end
        end
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (1 stop): Error bit RD[8] not set"); end
        end

        wait_idle();
        $display("Test 7 PASSED");

        // =============================================
        // Test 8: invalid_stop (two stop bit mode, first stop bit low)
        // =============================================
        $display("Test 8: invalid_stop (two stop bits, first stop bit low)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame_invalid_stop(8'h55, 1'b0, 2, 1'b1);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, first low): RxError not asserted"); end
        end
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, first low): Error bit not set"); end
        end

        wait_idle();
        $display("Test 8 PASSED");

        // =============================================
        // Test 9: invalid_stop (two stop bit mode, second stop bit low)
        // =============================================
        $display("Test 9: invalid_stop (two stop bits, second stop bit low)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Manually send frame: valid first stop, invalid second stop
        RxD <= 1'b0;  // start
        wait_ce_pulses(16);
        // 8 data bits
        for (int i = 0; i < 8; i++) begin
            RxD <= 1'b1;
            wait_ce_pulses(16);
        end
        // First stop bit (valid)
        RxD <= 1'b1;
        wait_ce_pulses(16);
        // Second stop bit (invalid - low)
        RxD <= 1'b0;
        wait_ce_pulses(16);
        RxD <= 1'b1;

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, second low): RxError not asserted"); end
        end
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, second low): Error bit not set"); end
        end

        wait_idle();
        $display("Test 9 PASSED");

        // =============================================
        // Test 10: invalid_stop with parity enabled
        // =============================================
        $display("Test 10: invalid_stop with parity enabled");
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b01;  // even parity
        Len     = 1'b1;

        // Send frame with correct parity but invalid stop
        // Data = 0x33 (00110011), even parity = 0 (4 ones)
        send_frame_invalid_stop(8'h33, 1'b0, 1, 1'b1);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (!RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop with parity: RxError not asserted"); end
        end
        if (RD[8] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop with parity: Error bit not set"); end
        end

        wait_idle();
        $display("Test 10 PASSED");

        // =============================================
        // Test 11: Verify RxStop deasserts after stop phase
        // =============================================
        $display("Test 11: RxStop deassertion after stop phase");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame(8'h00, 1'b0, 1, 1'b1);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        // After WE_RHR, we should transition out of stop state
        @(posedge Clk);
        if (RxStop) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop still asserted after frame completion"); end
        end

        wait_idle();
        $display("Test 11 PASSED");

        // =============================================
        // Test 12: One stop mode with 7-bit data and parity
        // =============================================
        $display("Test 12: One stop mode, 7-bit data, odd parity");
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b00;  // odd parity
        Len     = 1'b0;   // 7-bit data

        // Data = 0x55 (1010101 in 7 bits, 4 ones) -> odd parity = 1
        send_frame(8'h55, 1'b1, 1, 1'b0);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] one stop, 7-bit, odd parity: RxError asserted for valid frame"); end
        end
        if (RD[8] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] one stop, 7-bit, odd parity: Error bit set"); end
        end
        if (RD[6:0] !== 7'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] one stop, 7-bit, odd parity: Data mismatch"); end
        end

        wait_idle();
        $display("Test 12 PASSED");

        // =============================================
        // Test 13: Two stop mode with stick parity
        // =============================================
        $display("Test 13: Two stop mode, stick parity 0");
        NumStop = 1'b1;
        ParEn   = 1'b1;
        Par     = 2'b10;  // stick parity 0
        Len     = 1'b1;

        send_frame(8'hAA, 1'b0, 2, 1'b1);

        @(posedge Clk);
        while (!WE_RHR) @(posedge Clk);

        if (RxError) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] two stop, stick parity 0: RxError asserted for valid frame"); end
        end
        if (RD[8] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STOP_BITS] two stop, stick parity 0: Error bit set"); end
        end

        wait_idle();
        $display("Test 13 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_STOP_BITS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;
    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // DUT instantiation
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: 100MHz clock (10ns period)
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate a pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(*) begin
        CE_16x = (ce_counter == 4'd15);
    end

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        RxD <= 1'b1; // idle line
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: Wait for CE_16x pulse
    task automatic wait_ce();
        @(posedge Clk);
        while (!CE_16x)
            @(posedge Clk);
    endtask

    // Task: Transmit a complete UART frame (start bit, data, optional parity, stop bits)
    // Returns the expected RD value and whether an error is expected
    task automatic transmit_frame(
        input  [7:0] data,
        input        parity_en,
        input  [1:0] parity_type,
        input        num_stop,
        input        len,       // 0: 7 bits, 1: 8 bits
        input        inject_parity_error,  // force wrong parity bit
        input        inject_stop_error,    // force wrong stop bit(s)
        output [8:0] expected_rd,
        output       expect_error
    );
        reg [7:0] tx_data;
        reg       parity_bit;
        reg       calc_odd;
        reg       calc_even;
        reg       expect_par_err;
        reg       expect_frame_err;
        integer   i;
        integer   data_bits;
        reg [7:0] mask;

        data_bits = (len == 1'b0) ? 7 : 8;
        mask = (len == 1'b0) ? 8'h7F : 8'hFF;
        tx_data = data & mask;

        // Calculate expected parity
        calc_odd = ^tx_data;
        calc_even = ~calc_odd;

        case (parity_type)
            2'b00: parity_bit = calc_odd;   // odd parity
            2'b01: parity_bit = calc_even;  // even parity
            2'b10: parity_bit = 1'b0;       // stick parity 0
            2'b11: parity_bit = 1'b1;       // stick parity 1
            default: parity_bit = 1'b0;
        endcase

        // Determine expected error
        expect_par_err = 1'b0;
        expect_frame_err = 1'b0;

        if (parity_en) begin
            if (inject_parity_error) begin
                parity_bit = ~parity_bit;
                expect_par_err = 1'b1;
            end
        end

        if (inject_stop_error)
            expect_frame_err = 1'b1;

        // Expected RD: {error_bit, 8-bit data}
        // error_bit is 1 if any error (parity or framing)
        expected_rd = {1'b0, tx_data};
        if (expect_par_err || expect_frame_err)
            expected_rd[8] = 1'b1;

        expect_error = expect_par_err || expect_frame_err;

        // Drive start bit
        RxD <= 1'b0;
        wait_ce();

        // Drive data bits (LSB first)
        for (i = 0; i < data_bits; i = i + 1) begin
            RxD <= tx_data[i];
            wait_ce();
        end

        // Drive parity bit if enabled
        if (parity_en) begin
            RxD <= parity_bit;
            wait_ce();
        end

        // Drive stop bit(s)
        for (i = 0; i < (num_stop + 1); i = i + 1) begin
            if (inject_stop_error && i == 0)
                RxD <= 1'b0;  // bad stop bit
            else
                RxD <= 1'b1;  // good stop bit
            wait_ce();
        end

        // Return line to idle
        RxD <= 1'b1;
    endtask

    // Task: Wait until RxWait is asserted (receiver back to waiting state)
    task automatic wait_rxwait();
        integer timeout;
        timeout = 0;
        while (!RxWait && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for RxWait"); end
    endtask

    // Task: Wait until WE_RHR is asserted
    task automatic wait_we_rhr();
        integer timeout;
        timeout = 0;
        while (!WE_RHR && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Timeout waiting for WE_RHR"); end
    endtask

    // Task: Check that receiver is in waiting state and ready for next frame
    task automatic check_waiting_state();
        if (!RxWait)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait not asserted after error recovery"); end
        if (RxIdle)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxIdle should not be asserted in waiting state"); end
        if (RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError should be deasserted in waiting state"); end
    endtask

    // Task: Check error state and outputs
    task automatic check_error_state();
        integer timeout;
        timeout = 0;
        // Wait for RxError to be asserted
        while (!RxError && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted when error expected"); end

        // Verify error state is active
        if (!RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not high in error state"); end
        if (WE_RHR)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR should not be asserted in error state"); end
    endtask

    // Main test sequence
    initial begin
        reg [8:0] expected_rd;
        reg       expect_error;
        reg [7:0] test_data;

        Clk = 1'b0;
        Rst = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        ce_counter = 4'd0;

        // Apply reset
        apply_reset();

        // Verify initial waiting state
        if (!RxWait)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting state after reset"); end

        // ============================================
        // Test 1: Parity error detection and recovery
        // ============================================
        $display("Test 1: Parity error detection and recovery");
        Len <= 1'b1;      // 8 data bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity

        test_data = 8'hA5; // 10100101, odd parity should be 0 (4 ones -> even -> odd parity = 1)
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);

        // Check error state
        check_error_state();

        // Wait for recovery to waiting state
        wait_rxwait();
        check_waiting_state();

        // Verify we can receive a good frame after error
        $display("Test 1b: Receive good frame after parity error");
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after parity error recovery. Got %b, expected %b", RD, expected_rd); end
        if (WE_RHR !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for good frame after error"); end
        @(posedge Clk);
        if (WE_RHR !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR should be deasserted after one cycle"); end

        // ============================================
        // Test 2: Framing error detection and recovery
        // ============================================
        $display("Test 2: Framing error detection and recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;

        test_data = 8'h33;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);

        // Check error state
        check_error_state();

        // Wait for recovery to waiting state
        wait_rxwait();
        check_waiting_state();

        // Verify we can receive a good frame after framing error
        $display("Test 2b: Receive good frame after framing error");
        test_data = 8'hCC;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after framing error recovery. Got %b, expected %b", RD, expected_rd); end

        // ============================================
        // Test 3: Parity error with 7-bit data
        // ============================================
        $display("Test 3: Parity error with 7-bit data");
        Len <= 1'b0;      // 7 data bits
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b01;     // even parity

        test_data = 8'h55; // 7 bits: 1010101 (5 ones -> odd -> even parity should be 1)
        transmit_frame(test_data, 1'b1, 2'b01, 1'b0, 1'b0, 1'b1, 1'b0, expected_rd, expect_error);

        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // Good frame after error
        $display("Test 3b: Receive good 7-bit frame after parity error");
        test_data = 8'h55;
        transmit_frame(test_data, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch for 7-bit frame after parity error"); end

        // ============================================
        // Test 4: Framing error with 2 stop bits
        // ============================================
        $display("Test 4: Framing error with 2 stop bits");
        Len <= 1'b1;
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b0;

        test_data = 8'h0F;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);

        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // Good frame after error
        $display("Test 4b: Receive good frame with 2 stop bits after framing error");
        test_data = 8'hF0;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b1, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch for 2 stop bit frame after error"); end

        // ============================================
        // Test 5: Stick parity error
        // ============================================
        $display("Test 5: Stick parity 0 error");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b10;     // stick parity 0

        test_data = 8'h00; // all zeros, stick parity 0 should be 0
        transmit_frame(test_data, 1'b1, 2'b10, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);

        check_error_state();
        wait_rxwait();
        check_waiting_state();

        $display("Test 5b: Stick parity 1 error");
        Par <= 2'b11;     // stick parity 1
        test_data = 8'hFF; // all ones, stick parity 1 should be 1
        transmit_frame(test_data, 1'b1, 2'b11, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);

        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // ============================================
        // Test 6: Multiple consecutive errors
        // ============================================
        $display("Test 6: Multiple consecutive errors and recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;     // odd parity

        // First error: parity error
        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // Second error: framing error
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);
        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // Third error: parity error again
        test_data = 8'h33;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // Finally receive good frame
        $display("Test 6b: Receive good frame after multiple errors");
        test_data = 8'hCC;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch after multiple errors"); end
        if (RD[8] !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error bit set for good frame after multiple errors"); end

        // ============================================
        // Test 7: Error with 7-bit data and 2 stop bits
        // ============================================
        $display("Test 7: Error with 7-bit data and 2 stop bits");
        Len <= 1'b0;
        NumStop <= 1'b1;
        ParEn <= 1'b1;
        Par <= 2'b00;     // odd parity

        test_data = 8'h7F; // 7 bits: 1111111 (7 ones -> odd -> odd parity = 0)
        transmit_frame(test_data, 1'b1, 2'b00, 1'b1, 1'b0, 1'b1, 1'b1, expected_rd, expect_error);

        check_error_state();
        wait_rxwait();
        check_waiting_state();

        // Good frame after error
        $display("Test 7b: Receive good 7-bit 2-stop frame after error");
        test_data = 8'h7F;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD !== expected_rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD mismatch for 7-bit 2-stop frame after error"); end

        // ============================================
        // Test 8: Verify RxError deasserts after recovery
        // ============================================
        $display("Test 8: Verify RxError deasserts after recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;

        // Cause error
        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_state();

        // Wait for recovery
        wait_rxwait();

        // Verify RxError is deasserted
        if (RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError still asserted after recovery to waiting state"); end

        // Verify we are in waiting state
        check_waiting_state();

        // ============================================
        // Test 9: Error bit in RD is set correctly
        // ============================================
        $display("Test 9: Error bit in RD is set correctly on parity error");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;

        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b0, expected_rd, expect_error);
        check_error_state();

        // Check that RD has error bit set
        if (RD[8] !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD error bit not set on parity error. RD=%b", RD); end

        wait_rxwait();

        $display("Test 9b: Error bit in RD is set correctly on framing error");
        test_data = 8'h5A;
        transmit_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, expected_rd, expect_error);
        check_error_state();

        if (RD[8] !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RD error bit not set on framing error. RD=%b", RD); end

        wait_rxwait();

        // ============================================
        // Test 10: No false error on good frames
        // ============================================
        $display("Test 10: No false error on good frames after error recovery");
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b1;
        Par <= 2'b00;

        // Send good frame
        test_data = 8'hA5;
        transmit_frame(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0, 1'b0, expected_rd, expect_error);
        wait_we_rhr();
        if (RD[8] !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] False error bit set on good frame. RD=%b", RD); end
        if (RxError)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError asserted on good frame"); end

        // All tests passed
        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();
    tb_REQ_DATA_RECEPTION u_REQ_DATA_RECEPTION();
    tb_REQ_PARITY u_REQ_PARITY();
    tb_REQ_STOP_BITS u_REQ_STOP_BITS();
    tb_REQ_ERROR_RECOVERY u_REQ_ERROR_RECOVERY();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_START_DETECTION.__req_done && u_REQ_DATA_RECEPTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_STOP_BITS.__req_done && u_REQ_ERROR_RECOVERY.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
