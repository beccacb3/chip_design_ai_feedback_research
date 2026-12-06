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

    // Number of CE_16x pulses per bit period (16x oversampling)
    localparam int PULSES_PER_BIT = 16;

    // Helper: generate a single CE_16x pulse (one cycle wide)
    task automatic gen_ce_pulse;
        @(negedge Clk);
        CE_16x = 1'b1;
        @(negedge Clk);
        CE_16x = 1'b0;
    endtask

    // Helper: drive a single bit for PULSES_PER_BIT CE_16x pulses
    task automatic drive_bit(input bit value);
        int p;
        RxD = value;
        for (p = 0; p < PULSES_PER_BIT; p++) begin
            gen_ce_pulse();
        end
    endtask

    // Helper: send a complete UART frame and return the captured RD and WE_RHR
    task automatic send_frame(
        input  [7:0] data_byte,
        input         parity_bit,
        input         stop_bit1,
        input         stop_bit2,
        output [8:0]  captured_rd,
        output        we_seen
    );
        reg [8:0] local_rd;
        reg       we_detected;
        int       b, i;
        begin
            we_detected = 1'b0;
            local_rd    = 9'hXXX;

            // Start bit
            drive_bit(1'b0);

            // Data bits (LSB first)
            for (b = 0; b < (Len ? 8 : 7); b++) begin
                drive_bit(data_byte[b]);
            end

            // Parity bit (if enabled)
            if (ParEn) begin
                drive_bit(parity_bit);
            end

            // Stop bit(s)
            drive_bit(stop_bit1);
            if (NumStop) begin
                drive_bit(stop_bit2);
            end

            // After stop bits, monitor WE_RHR over the next 4 CE pulses
            for (i = 0; i < 4; i++) begin
                @(negedge Clk);
                if (WE_RHR) begin
                    if (we_detected) begin
                        $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted more than once per frame");
                    end
                    we_detected = 1'b1;
                    local_rd    = RD;
                end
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
    // Par: 00=odd, 01=even, 10=stick-0, 11=stick-1
    function automatic bit compute_parity(
        input [7:0] data,
        input        len,
        input [1:0]  par_type,
        input        par_en
    );
        reg [7:0] masked_data;
        reg       parity;
        begin
            if (!par_en) begin
                return 1'b0;
            end
            masked_data = len ? data : {1'b0, data[6:0]};
            parity = ^masked_data;
            case (par_type)
                2'b00: return ~parity;   // odd
                2'b01: return  parity;   // even
                2'b10: return 1'b0;      // stick-0
                2'b11: return 1'b1;      // stick-1
                default: return 1'b0;
            endcase
        end
    endfunction

    // Test control
    integer test_num;
    reg [8:0] cap_rd;
    reg       we_seen;
    reg [7:0] test_data;
    reg       exp_par_bit;
    int       i;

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
        Len     = 1'b1;
        NumStop = 1'b0;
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
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'h55;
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
        Par     = 2'b00;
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
        NumStop = 1'b1;
        ParEn   = 1'b1;
        Par     = 2'b01;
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
        Par     = 2'b00;
        test_data = 8'hA5;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, ~exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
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
        NumStop = 1'b1;
        ParEn   = 1'b0;
        test_data = 8'h5A;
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
        Par     = 2'b01;
        test_data = 8'h0F;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, ~exp_par_bit, 1'b0, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on combined error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on combined error", test_num);

        // =============================================
        // Test 11: output_disabled - verify that WE_RHR is not asserted spuriously
        // =============================================
        test_num = 11;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'h11;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        for (i = 0; i < 10; i++) begin
            gen_ce_pulse();
            @(negedge Clk);
            if (WE_RHR)
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR asserted spuriously after frame", test_num);
        end

        // =============================================
        // Test 12: output_enabled - stick-0 parity (Par=10), correct
        // =============================================
        test_num = 12;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b10;
        test_data = 8'hAA;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted for stick-0 parity", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0 for correct stick-0 parity", test_num);

        // =============================================
        // Test 13: error_output_enabled - stick-0 parity error (send 1)
        // =============================================
        test_num = 13;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b10;
        test_data = 8'h55;
        send_frame(test_data, 1'b1, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on stick-0 parity error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on stick-0 parity error", test_num);

        // =============================================
        // Test 14: output_enabled - stick-1 parity (Par=11), correct
        // =============================================
        test_num = 14;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b11;
        test_data = 8'h33;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted for stick-1 parity", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0 for correct stick-1 parity", test_num);

        // =============================================
        // Test 15: error_output_enabled - stick-1 parity error (send 0)
        // =============================================
        test_num = 15;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b11;
        test_data = 8'h33;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted on stick-1 parity error", test_num);
        if (cap_rd[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch", test_num);
        if (cap_rd[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 1 on stick-1 parity error", test_num);

        // =============================================
        // Test 16: output_enabled - 7 bits with parity, correct
        // =============================================
        test_num = 16;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b00;
        test_data = 8'h7F;
        exp_par_bit = compute_parity(test_data, Len, Par, ParEn);
        send_frame(test_data, exp_par_bit, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR not asserted", test_num);
        if (cap_rd[6:0] !== test_data[6:0])
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD data mismatch (7-bit with parity)", test_num);
        if (cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD error bit should be 0", test_num);

        // =============================================
        // Test 17: output_enabled - back-to-back frames, ensure RD updates correctly
        // =============================================
        test_num = 17;
        Len     = 1'b1;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        test_data = 8'h12;
        send_frame(test_data, 1'b0, 1'b1, 1'b0, cap_rd, we_seen);
        if (!we_seen || cap_rd[7:0] !== test_data || cap_rd[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: First frame failed", test_num);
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
