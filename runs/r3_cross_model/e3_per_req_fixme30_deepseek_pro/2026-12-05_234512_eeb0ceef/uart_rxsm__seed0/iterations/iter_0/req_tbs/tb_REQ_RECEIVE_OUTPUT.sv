module tb_REQ_RECEIVE_OUTPUT;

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

    // Helper: generate CE_16x pulses (one cycle every 16 clocks)
    task automatic gen_ce_pulse;
        @(negedge Clk);
        CE_16x = 1'b1;
        @(negedge Clk);
        CE_16x = 1'b0;
    endtask

    // Helper: wait for N CE_16x pulses
    task automatic wait_ce_pulses(input int n);
        for (int i = 0; i < n; i++) begin
            gen_ce_pulse();
        end
    endtask

    // Helper: send a complete UART frame and return the captured RD and WE_RHR
    // This task drives RxD, waits for the DUT to process the frame, and checks
    // that WE_RHR pulses exactly once at the end of a valid frame.
    // It returns the captured RD value and whether WE_RHR was seen.
    task automatic send_frame(
        input  [7:0] data_byte,
        input         parity_bit,   // actual parity bit to send (ignored if ParEn=0)
        input         stop_bit1,
        input         stop_bit2,    // only used if NumStop=1
        output [8:0]  captured_rd,
        output        we_seen
    );
        reg [8:0] local_rd;
        reg       local_we;
        reg       we_detected;
        begin
            we_detected = 1'b0;
            local_rd    = 9'hXXX;

            // Start bit
            RxD = 1'b0;
            wait_ce_pulses(1);  // one CE pulse to sample start bit

            // Data bits (LSB first)
            for (int b = 0; b < (Len ? 8 : 7); b++) begin
                RxD = data_byte[b];
                wait_ce_pulses(1);
            end

            // Parity bit (if enabled)
            if (ParEn) begin
                RxD = parity_bit;
                wait_ce_pulses(1);
            end

            // Stop bit(s)
            RxD = stop_bit1;
            wait_ce_pulses(1);
            if (NumStop) begin
                RxD = stop_bit2;
                wait_ce_pulses(1);
            end

            // After stop bits, the DUT should assert WE_RHR for one CE_16x cycle
            // if the frame is valid. We monitor WE_RHR during the next few CE pulses.
            // The DUT asserts WE_RHR in the state after stop bits.
            // We'll check for WE_RHR over the next 4 CE pulses to be safe.
            for (int i = 0; i < 4; i++) begin
                @(negedge Clk);
                if (WE_RHR) begin
                    if (we_detected) begin
                        $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted more than once per frame");
                    end
                    we_detected = 1'b1;
                    local_rd    = RD;
                end
                // Advance time with CE pulses
                if (i < 3) begin
                    CE_16x = 1'b1;
                    @(negedge Clk);
                    CE_16x = 1'b0;
                end
            end

            // Return to idle line state
            RxD = 1'b1;

            captured_rd = local_rd;
            we_seen     = we_detected;
        end
    endtask

    // Helper: compute expected parity bit
    function automatic bit compute_parity(
        input [7:0] data,
        input        len,      // 0:7bits, 1:8bits
        input [1:0]  par_type, // 00:odd, 01:even, 10/11:stick
        input        par_en
    );
        reg [7:0] masked_data;
        reg       parity;
        begin
            if (!par_en) begin
                compute_parity = 1'b0;
                return;
            end
            masked_data = len ? data : {1'b0, data[6:0]};
            parity = ^masked_data;
            case (par_type)
                2'b00: compute_parity = ~parity;  // odd
                2'b01: compute_parity =  parity;  // even
                default: compute_parity = 1'b0;   // stick parity (assume 0 for simplicity; spec says 10/11 stick)
            endcase
        end
    endfunction

    // Helper: compute expected RD[8] error bit
    function automatic bit expected_error_bit(
        input        par_en,
        input        par_err,   // 1 if parity mismatch
        input        frame_err  // 1 if stop bit(s) incorrect
    );
        expected_error_bit = (par_en && par_err) || frame_err;
    endfunction

    // Test control
    integer test_num;
    reg [8:0] cap_rd;
    reg       we_seen;
    reg [7:0] test_data;
    reg       exp_par_bit;
    reg       exp_err_bit;
    reg       frame_err;
    reg       par_err;

    initial begin
        // Initialize
        Clk    = 1'b0;
        Rst    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;

        // Apply reset
        repeat(5) @(negedge Clk);
        Rst = 1'b0;
        repeat(5) @(negedge Clk);

        // =============================================
        // Test 1: output_enabled - basic valid frame, 8 bits, no parity, 1 stop
        // =============================================
        test_num = 1;
        Len     = 1'b1;   // 8 bits
        NumStop = 1'b0;   // 1 stop bit
        ParEn   = 1'b0;
        test_data = 8'hA5;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted for valid frame", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch. Expected 0x%h, got 0x%h",
                    test_num, test_data, cap_rd[7:0]);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0, got %b", test_num, cap_rd[8]);

        // =============================================
        // Test 2: output_enabled - 7 bits, no parity, 1 stop
        // =============================================
        test_num = 2;
        Len     = 1'b0;   // 7 bits
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'h55; // only lower 7 bits matter
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        if (cap_rd[6:0] !== test_data[6:0])
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch (7-bit). Expected 0x%h, got 0x%h",
                    test_num, {1'b0, test_data[6:0]}, cap_rd[7:0]);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0", test_num);

        // =============================================
        // Test 3: output_enabled - 8 bits, odd parity, correct parity, 1 stop
        // =============================================
        test_num = 3;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b00; // odd parity
        test_data = 8'h3C;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0 with correct parity", test_num);

        // =============================================
        // Test 4: output_enabled - 8 bits, even parity, correct parity, 2 stop bits
        // =============================================
        test_num = 4;
        Len     = 1'b1;
        NumStop = 1'b1; // 2 stop bits
        ParEn   = 1'b1;
        Par     = 2'b01; // even parity
        test_data = 8'hFF;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, exp_par_bit, 1'b1, 1'b1, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0", test_num);

        // =============================================
        // Test 5: valid_output_zero - all-zero data, 8 bits, no parity
        // =============================================
        test_num = 5;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'h00;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted for zero data", test_num);
        if (cap_rd[7:0] !== 8'h00)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch for zero", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0", test_num);

        // =============================================
        // Test 6: valid_output_nonzero - all-ones data, 8 bits, no parity
        // =============================================
        test_num = 6;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'hFF;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted for all-ones", test_num);
        if (cap_rd[7:0] !== 8'hFF)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch for all-ones", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0", test_num);

        // =============================================
        // Test 7: error_output_enabled - parity error, 8 bits, odd parity, wrong parity bit
        // =============================================
        test_num = 7;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b00; // odd parity
        test_data = 8'hA5;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        // Send wrong parity bit
        send_frame(test_data, ~exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        // With parity error, WE_RHR should still be asserted (data is transferred with error bit set)
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on parity error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch on parity error", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on parity error, got %b", test_num, cap_rd[8]);

        // =============================================
        // Test 8: error_output_enabled - framing error (stop bit 0), 8 bits, no parity, 1 stop
        // =============================================
        test_num = 8;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'hC3;
        // Send invalid stop bit (0 instead of 1)
        send_frame(test_data, 1'b0, 1'b0, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on framing error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch on framing error", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on framing error, got %b", test_num, cap_rd[8]);

        // =============================================
        // Test 9: error_output_enabled - framing error on second stop bit, 2 stop bits, no parity
        // =============================================
        test_num = 9;
        Len     = 1'b1;
        NumStop = 1'b1; // 2 stop bits
        ParEn   = 1'b0;
        test_data = 8'h5A;
        // First stop bit correct, second stop bit incorrect
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on second stop bit framing error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on framing error", test_num);

        // =============================================
        // Test 10: error_output_enabled - both parity and framing error
        // =============================================
        test_num = 10;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b01; // even parity
        test_data = 8'h0F;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        // Send wrong parity and wrong stop bit
        send_frame(test_data, ~exp_par_bit, 1'b0, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on combined error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on combined error", test_num);

        // =============================================
        // Test 11: output_disabled - verify that WE_RHR is not asserted spuriously
        // We'll check that after a frame, WE_RHR goes low and stays low until next frame.
        // =============================================
        test_num = 11;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'h11;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        // Now wait several CE pulses and ensure WE_RHR stays low
        for (int i = 0; i < 10; i++) begin
            wait_ce_pulses(1);
            @(negedge Clk);
            if (WE_RHR)
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR asserted spuriously after frame", test_num);
        end

        // =============================================
        // Test 12: output_enabled - stick parity (Par=10), correct stick parity (0)
        // =============================================
        test_num = 12;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b10; // stick parity (assume 0)
        test_data = 8'hAA;
        // For stick parity, expected parity bit is 0
        exp_par_bit = 1'b0;
        send_frame(test_data, exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted for stick parity", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0 for correct stick parity", test_num);

        // =============================================
        // Test 13: error_output_enabled - stick parity error (Par=10, send 1)
        // =============================================
        test_num = 13;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b10; // stick parity 0
        test_data = 8'h55;
        // Send wrong stick parity (1 instead of 0)
        send_frame(test_data, 1'b1, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on stick parity error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on stick parity error", test_num);

        // =============================================
        // Test 14: output_enabled - 7 bits with parity, correct
        // =============================================
        test_num = 14;
        Len     = 1'b0; // 7 bits
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b00; // odd parity
        test_data = 8'h7F; // only 7 bits used
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        if (cap_rd[6:0] !== test_data[6:0])
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch (7-bit with parity)", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0", test_num);

        // =============================================
        // Test 15: output_enabled - back-to-back frames, ensure RD updates correctly
        // =============================================
        test_num = 15;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        // First frame
        test_data = 8'h12;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen || cap_rd[7:0] !== test_data || cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: First frame failed", test_num);
        // Second frame immediately after
        test_data = 8'h34;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen || cap_rd[7:0] !== test_data || cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: Second frame failed", test_num);

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

endmodule
