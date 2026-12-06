module tb_REQ_DATA_RECEPTION;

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

    // CE_16x generation: continuous 16x oversampling clock enable
    // CE_16x is high for one Clk cycle every 16 Clk cycles
    // This provides the DUT with a consistent sampling reference
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst) begin
            ce_counter <= 4'd0;
            CE_16x <= 1'b0;
        end else begin
            if (ce_counter == 4'd15) begin
                ce_counter <= 4'd0;
                CE_16x <= 1'b1;
            end else begin
                ce_counter <= ce_counter + 4'd1;
                CE_16x <= 1'b0;
            end
        end
    end

    // Internal testbench variables
    integer test_num;
    logic [8:0] captured_RD;
    logic       captured_WE;

    // Task: Apply reset
    task apply_reset;
        Rst <= 1'b1;
        RxD <= 1'b1; // idle line
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        // After reset, DUT should be in idle/wait state
        // Wait a few cycles for state to settle
        repeat(5) @(posedge Clk);
    endtask

    // Task: Wait for N bit periods (each bit period = 16 CE_16x cycles)
    // We align bit transitions to occur just after a CE_16x pulse
    // to avoid sampling races. The DUT samples on CE_16x edges.
    task wait_bit_periods;
        input int n;
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                // Wait for 16 CE_16x cycles (one bit period)
                // We count CE_16x pulses
                repeat(16) @(posedge Clk iff CE_16x);
            end
        end
    endtask

    // Task: Wait for a specific number of CE_16x pulses
    task wait_ce_pulses;
        input int n;
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge Clk iff CE_16x);
            end
        end
    endtask

    // Task: Transmit a complete UART frame and check results
    task transmit_frame;
        input logic [7:0] data_bits;
        input logic       len;
        input logic       num_stop;
        input logic       par_en;
        input logic [1:0] par;
        input logic       expected_error;
        input logic [7:0] expected_data_val;
        input logic       expected_we;

        logic       parity_bit;
        integer     num_data_bits;
        logic [7:0] data_to_send;
        logic [7:0] received_data;
        logic       error_bit;
        logic       we_received;
        integer     i;
        integer     w;

        begin
            num_data_bits = (len == 1'b0) ? 7 : 8;
            data_to_send = data_bits;

            // Calculate expected parity bit
            if (par_en) begin
                case (par)
                    2'b00: parity_bit = ~(^data_to_send[num_data_bits-1:0]); // odd parity
                    2'b01: parity_bit = ^data_to_send[num_data_bits-1:0];    // even parity
                    2'b10: parity_bit = 1'b0; // stick parity 0
                    2'b11: parity_bit = 1'b1; // stick parity 1
                    default: parity_bit = 1'b0;
                endcase
            end else begin
                parity_bit = 1'b0; // not used
            end

            // Set DUT configuration
            Len <= len;
            NumStop <= num_stop;
            ParEn <= par_en;
            Par <= par;

            // Ensure line is idle (high) before start bit
            RxD <= 1'b1;
            wait_bit_periods(2); // wait a couple of bit times

            // Start bit: pull low
            // Drive RxD just after a CE_16x pulse to avoid race
            @(posedge Clk iff CE_16x);
            RxD <= 1'b0;
            wait_bit_periods(1); // one bit period

            // Transmit data bits LSB first
            for (i = 0; i < num_data_bits; i++) begin
                RxD <= data_to_send[i];
                wait_bit_periods(1);
            end

            // Transmit parity bit if enabled
            if (par_en) begin
                RxD <= parity_bit;
                wait_bit_periods(1);
            end

            // Transmit stop bit(s)
            // Stop bit is high
            RxD <= 1'b1;
            wait_bit_periods(1);
            if (num_stop == 1'b1) begin
                // Second stop bit
                RxD <= 1'b1;
                wait_bit_periods(1);
            end

            // After stop bit(s), the DUT should assert WE_RHR for one CE_16x cycle
            // if no error, or go to error state.
            // We need to capture RD and WE_RHR at the appropriate time.
            // The DUT asserts WE_RHR in the state after stop bit verification.
            // We'll wait a few CE_16x cycles and check.

            // Wait for DUT to process and assert WE_RHR
            // The DUT will assert WE_RHR for one CE_16x cycle when data is ready.
            // We'll monitor WE_RHR over the next few CE_16x cycles.
            we_received = 1'b0;
            captured_RD = 9'h0;
            for (w = 0; w < 5; w++) begin
                wait_ce_pulses(1);
                if (WE_RHR) begin
                    captured_RD = RD;
                    we_received = 1'b1;
                end
            end

            // Check results
            if (expected_we) begin
                if (!we_received) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Expected WE_RHR but not received", test_num);
                end
                // Check data
                received_data = captured_RD[7:0];
                error_bit = captured_RD[8];
                if (received_data !== expected_data_val) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Data mismatch. Expected 0x%0h, got 0x%0h",
                           test_num, expected_data_val, received_data);
                end
                if (error_bit !== expected_error) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Error bit mismatch. Expected %0d, got %0d",
                           test_num, expected_error, error_bit);
                end
            end else begin
                // If we don't expect WE_RHR (e.g., error case), we should not see it
                if (we_received) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: WE_RHR asserted unexpectedly", test_num);
                end
            end

            // After frame, return to idle
            RxD <= 1'b1;
            wait_bit_periods(2);
        end
    endtask

    // Task: Run a specific test scenario
    task run_test;
        input string    scenario_name;
        input logic     len;
        input logic [7:0] data;
        input logic     num_stop;
        input logic     par_en;
        input logic [1:0] par;
        input logic     expected_error;
        input logic [7:0] expected_data;
        input logic     expected_we;
        begin
            $display("Running test %0d: %s", test_num, scenario_name);
            transmit_frame(data, len, num_stop, par_en, par, expected_error, expected_data, expected_we);
            test_num++;
        end
    endtask

    // Initial block: main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        test_num = 0;

        // Apply reset
        apply_reset();

        // Verify initial state: RxIdle or RxWait should be high
        if (!(RxIdle || RxWait)) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] After reset, neither RxIdle nor RxWait is asserted");
        end

        // ============================================
        // Test scenarios for REQ_DATA_RECEPTION
        // ============================================

        // Scenario: length_zero (7-bit mode)
        // Test 0: Receive 7-bit data, no parity, 1 stop bit, all zeros
        run_test("length_zero: 7-bit all zeros", 1'b0, 8'h00, 1'b0, 1'b0, 2'b00, 1'b0, 8'h00, 1'b1);

        // Test 1: Receive 7-bit data, no parity, 1 stop bit, all ones (0x7F)
        run_test("length_zero: 7-bit all ones", 1'b0, 8'h7F, 1'b0, 1'b0, 2'b00, 1'b0, 8'h7F, 1'b1);

        // Test 2: Receive 7-bit data, no parity, 1 stop bit, alternating pattern 0x55
        run_test("length_zero: 7-bit 0x55", 1'b0, 8'h55, 1'b0, 1'b0, 2'b00, 1'b0, 8'h55, 1'b1);

        // Test 3: Receive 7-bit data, no parity, 1 stop bit, pattern 0x2A
        run_test("length_zero: 7-bit 0x2A", 1'b0, 8'h2A, 1'b0, 1'b0, 2'b00, 1'b0, 8'h2A, 1'b1);

        // Scenario: length_one (8-bit mode)
        // Test 4: Receive 8-bit data, no parity, 1 stop bit, all zeros
        run_test("length_one: 8-bit all zeros", 1'b1, 8'h00, 1'b0, 1'b0, 2'b00, 1'b0, 8'h00, 1'b1);

        // Test 5: Receive 8-bit data, no parity, 1 stop bit, all ones (0xFF)
        run_test("length_one: 8-bit all ones", 1'b1, 8'hFF, 1'b0, 1'b0, 2'b00, 1'b0, 8'hFF, 1'b1);

        // Test 6: Receive 8-bit data, no parity, 1 stop bit, pattern 0xAA
        run_test("length_one: 8-bit 0xAA", 1'b1, 8'hAA, 1'b0, 1'b0, 2'b00, 1'b0, 8'hAA, 1'b1);

        // Test 7: Receive 8-bit data, no parity, 1 stop bit, pattern 0x55
        run_test("length_one: 8-bit 0x55", 1'b1, 8'h55, 1'b0, 1'b0, 2'b00, 1'b0, 8'h55, 1'b1);

        // Scenario: receive_zero (receive a zero value)
        // Test 8: 7-bit zero with odd parity
        run_test("receive_zero: 7-bit zero odd parity", 1'b0, 8'h00, 1'b0, 1'b1, 2'b00, 1'b0, 8'h00, 1'b1);

        // Test 9: 8-bit zero with even parity
        run_test("receive_zero: 8-bit zero even parity", 1'b1, 8'h00, 1'b0, 1'b1, 2'b01, 1'b0, 8'h00, 1'b1);

        // Scenario: receive_one (receive a one value)
        // Test 10: 7-bit one (0x01) with odd parity
        run_test("receive_one: 7-bit 0x01 odd parity", 1'b0, 8'h01, 1'b0, 1'b1, 2'b00, 1'b0, 8'h01, 1'b1);

        // Test 11: 8-bit one (0x01) with even parity
        run_test("receive_one: 8-bit 0x01 even parity", 1'b1, 8'h01, 1'b0, 1'b1, 2'b01, 1'b0, 8'h01, 1'b1);

        // Scenario: last_bit_seven (verify the 7th bit is correctly received in 7-bit mode)
        // Test 12: 7-bit mode, set only bit 6 (the last data bit, 0x40)
        run_test("last_bit_seven: 7-bit 0x40", 1'b0, 8'h40, 1'b0, 1'b0, 2'b00, 1'b0, 8'h40, 1'b1);

        // Test 13: 7-bit mode, set only bit 6 with odd parity
        run_test("last_bit_seven: 7-bit 0x40 odd parity", 1'b0, 8'h40, 1'b0, 1'b1, 2'b00, 1'b0, 8'h40, 1'b1);

        // Test 14: 7-bit mode, set only bit 6 with even parity
        run_test("last_bit_seven: 7-bit 0x40 even parity", 1'b0, 8'h40, 1'b0, 1'b1, 2'b01, 1'b0, 8'h40, 1'b1);

        // Scenario: last_bit_eight (verify the 8th bit is correctly received in 8-bit mode)
        // Test 15: 8-bit mode, set only bit 7 (the last data bit, 0x80)
        run_test("last_bit_eight: 8-bit 0x80", 1'b1, 8'h80, 1'b0, 1'b0, 2'b00, 1'b0, 8'h80, 1'b1);

        // Test 16: 8-bit mode, set only bit 7 with odd parity
        run_test("last_bit_eight: 8-bit 0x80 odd parity", 1'b1, 8'h80, 1'b0, 1'b1, 2'b00, 1'b0, 8'h80, 1'b1);

        // Test 17: 8-bit mode, set only bit 7 with even parity
        run_test("last_bit_eight: 8-bit 0x80 even parity", 1'b1, 8'h80, 1'b0, 1'b1, 2'b01, 1'b0, 8'h80, 1'b1);

        // Additional corner cases: 2 stop bits
        // Test 18: 8-bit data, 2 stop bits, no parity
        run_test("8-bit 2 stop bits", 1'b1, 8'hA5, 1'b1, 1'b0, 2'b00, 1'b0, 8'hA5, 1'b1);

        // Test 19: 7-bit data, 2 stop bits, no parity
        run_test("7-bit 2 stop bits", 1'b0, 8'h55, 1'b1, 1'b0, 2'b00, 1'b0, 8'h55, 1'b1);

        // Stick parity tests
        // Test 20: 8-bit data, stick parity 0 (Par=10)
        run_test("8-bit stick parity 0", 1'b1, 8'h33, 1'b0, 1'b1, 2'b10, 1'b0, 8'h33, 1'b1);

        // Test 21: 8-bit data, stick parity 1 (Par=11)
        run_test("8-bit stick parity 1", 1'b1, 8'h33, 1'b0, 1'b1, 2'b11, 1'b0, 8'h33, 1'b1);

        // Test 22: 7-bit data, stick parity 0
        run_test("7-bit stick parity 0", 1'b0, 8'h55, 1'b0, 1'b1, 2'b10, 1'b0, 8'h55, 1'b1);

        // Test 23: 7-bit data, stick parity 1
        run_test("7-bit stick parity 1", 1'b0, 8'h55, 1'b0, 1'b1, 2'b11, 1'b0, 8'h55, 1'b1);

        // Parity error tests (expected_error = 1, but WE_RHR should still be asserted with error bit set)
        // Test 24: 8-bit data, odd parity, but we send wrong parity bit
        begin
            logic [7:0] data_val;
            logic       len_val;
            logic       num_stop_val;
            logic       par_en_val;
            logic [1:0] par_val;
            logic       parity_bit_wrong;
            integer     i;
            integer     w;

            data_val = 8'hA5;
            len_val = 1'b1;
            num_stop_val = 1'b0;
            par_en_val = 1'b1;
            par_val = 2'b00; // odd parity
            // Calculate correct odd parity: ~^data_val[7:0] = ~(1) = 0
            // Send wrong parity: 1
            parity_bit_wrong = 1'b1;
            $display("Running test %0d: Parity error injection 8-bit odd parity", test_num);
            // Manually transmit with wrong parity
            Len <= len_val;
            NumStop <= num_stop_val;
            ParEn <= par_en_val;
            Par <= par_val;
            RxD <= 1'b1;
            wait_bit_periods(2);
            // Start bit
            @(posedge Clk iff CE_16x);
            RxD <= 1'b0;
            wait_bit_periods(1);
            // Data bits
            for (i = 0; i < 8; i++) begin
                RxD <= data_val[i];
                wait_bit_periods(1);
            end
            // Wrong parity bit
            RxD <= parity_bit_wrong;
            wait_bit_periods(1);
            // Stop bit
            RxD <= 1'b1;
            wait_bit_periods(1);
            // Check for WE_RHR with error bit
            captured_WE = 1'b0;
            captured_RD = 9'h0;
            for (w = 0; w < 5; w++) begin
                wait_ce_pulses(1);
                if (WE_RHR) begin
                    captured_RD = RD;
                    captured_WE = 1'b1;
                end
            end
            if (!captured_WE) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Expected WE_RHR on parity error", test_num);
            end
            if (captured_RD[7:0] !== data_val) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Data mismatch on parity error. Expected 0x%0h, got 0x%0h",
                       test_num, data_val, captured_RD[7:0]);
            end
            if (captured_RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Error bit not set on parity error", test_num);
            end
            test_num++;
            RxD <= 1'b1;
            wait_bit_periods(2);
        end

        // Test 25: 7-bit data, even parity error
        begin
            logic [7:0] data_val;
            logic       len_val;
            logic       num_stop_val;
            logic       par_en_val;
            logic [1:0] par_val;
            logic       parity_bit_wrong;
            integer     i;
            integer     w;

            data_val = 8'h55; // 7-bit: 0x55, even parity should be 1 (^0x55 = 1)
            len_val = 1'b0;
            num_stop_val = 1'b0;
            par_en_val = 1'b1;
            par_val = 2'b01; // even parity
            parity_bit_wrong = 1'b0; // wrong: send 0 instead of 1
            $display("Running test %0d: Parity error injection 7-bit even parity", test_num);
            Len <= len_val;
            NumStop <= num_stop_val;
            ParEn <= par_en_val;
            Par <= par_val;
            RxD <= 1'b1;
            wait_bit_periods(2);
            @(posedge Clk iff CE_16x);
            RxD <= 1'b0;
            wait_bit_periods(1);
            for (i = 0; i < 7; i++) begin
                RxD <= data_val[i];
                wait_bit_periods(1);
            end
            RxD <= parity_bit_wrong;
            wait_bit_periods(1);
            RxD <= 1'b1;
            wait_bit_periods(1);
            captured_WE = 1'b0;
            captured_RD = 9'h0;
            for (w = 0; w < 5; w++) begin
                wait_ce_pulses(1);
                if (WE_RHR) begin
                    captured_RD = RD;
                    captured_WE = 1'b1;
                end
            end
            if (!captured_WE) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Expected WE_RHR on parity error", test_num);
            end
            if (captured_RD[6:0] !== data_val[6:0]) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Data mismatch on parity error", test_num);
            end
            if (captured_RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Error bit not set on parity error", test_num);
            end
            test_num++;
            RxD <= 1'b1;
            wait_bit_periods(2);
        end

        // Framing error test: stop bit not high
        // Test 26: 8-bit data, no parity, 1 stop bit, but stop bit is low (framing error)
        begin
            logic [7:0] data_val;
            logic       len_val;
            logic       num_stop_val;
            logic       par_en_val;
            logic [1:0] par_val;
            integer     i;
            integer     w;

            data_val = 8'hA5;
            len_val = 1'b1;
            num_stop_val = 1'b0;
            par_en_val = 1'b0;
            par_val = 2'b00;
            $display("Running test %0d: Framing error (stop bit low)", test_num);
            Len <= len_val;
            NumStop <= num_stop_val;
            ParEn <= par_en_val;
            Par <= par_val;
            RxD <= 1'b1;
            wait_bit_periods(2);
            @(posedge Clk iff CE_16x);
            RxD <= 1'b0;
            wait_bit_periods(1);
            for (i = 0; i < 8; i++) begin
                RxD <= data_val[i];
                wait_bit_periods(1);
            end
            // Stop bit low (error)
            RxD <= 1'b0;
            wait_bit_periods(1);
            // Check for WE_RHR with error bit
            captured_WE = 1'b0;
            captured_RD = 9'h0;
            for (w = 0; w < 5; w++) begin
                wait_ce_pulses(1);
                if (WE_RHR) begin
                    captured_RD = RD;
                    captured_WE = 1'b1;
                end
            end
            if (!captured_WE) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Expected WE_RHR on framing error", test_num);
            end
            if (captured_RD[7:0] !== data_val) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Data mismatch on framing error", test_num);
            end
            if (captured_RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Error bit not set on framing error", test_num);
            end
            test_num++;
            RxD <= 1'b1;
            wait_bit_periods(2);
        end

        // Test 27: 7-bit data, 2 stop bits, second stop bit low (framing error)
        begin
            logic [7:0] data_val;
            logic       len_val;
            logic       num_stop_val;
            logic       par_en_val;
            logic [1:0] par_val;
            integer     i;
            integer     w;

            data_val = 8'h55;
            len_val = 1'b0;
            num_stop_val = 1'b1;
            par_en_val = 1'b0;
            par_val = 2'b00;
            $display("Running test %0d: Framing error (2nd stop bit low)", test_num);
            Len <= len_val;
            NumStop <= num_stop_val;
            ParEn <= par_en_val;
            Par <= par_val;
            RxD <= 1'b1;
            wait_bit_periods(2);
            @(posedge Clk iff CE_16x);
            RxD <= 1'b0;
            wait_bit_periods(1);
            for (i = 0; i < 7; i++) begin
                RxD <= data_val[i];
                wait_bit_periods(1);
            end
            // First stop bit high
            RxD <= 1'b1;
            wait_bit_periods(1);
            // Second stop bit low (error)
            RxD <= 1'b0;
            wait_bit_periods(1);
            captured_WE = 1'b0;
            captured_RD = 9'h0;
            for (w = 0; w < 5; w++) begin
                wait_ce_pulses(1);
                if (WE_RHR) begin
                    captured_RD = RD;
                    captured_WE = 1'b1;
                end
            end
            if (!captured_WE) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Expected WE_RHR on framing error", test_num);
            end
            if (captured_RD[6:0] !== data_val[6:0]) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Data mismatch on framing error", test_num);
            end
            if (captured_RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: Error bit not set on framing error", test_num);
            end
            test_num++;
            RxD <= 1'b1;
            wait_bit_periods(2);
        end

        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

endmodule
