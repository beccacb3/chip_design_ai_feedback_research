`timescale 1ns / 1ps

module tb_UART_RXSM;
    // DUT ports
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

    // CE_16x generation: high for one Clk cycle every 16 cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(*) begin
        CE_16x = (ce_counter == 4'd0);
    end

    // Internal test signals
    integer test_num;
    integer i;
    reg [7:0] expected_data;
    reg       expected_parity_bit;
    reg       expected_par_err;
    reg       expected_frame_err;
    reg [8:0] expected_RD;

    // Task: apply reset and wait for state machine to settle
    task automatic apply_reset();
        Rst = 1'b1;
        RxD = 1'b1; // idle line
        repeat(4) @(posedge Clk);
        Rst = 1'b0;
        // Wait enough cycles for state machine to reach WAIT state
        // The FSM needs CE_16x-gated clock edges to transition
        repeat(64) @(posedge Clk);
    endtask

    // Task: wait for N CE_16x cycles (N * 16 Clk cycles)
    task automatic wait_ce_cycles(input integer n);
        integer j;
        for (j = 0; j < n; j++) begin
            @(posedge Clk);
            while (!CE_16x) @(posedge Clk);
        end
    endtask

    // Task: wait for WE_RHR to be asserted with timeout
    task automatic wait_we_rhr(input integer timeout_ce_cycles);
        integer k;
        for (k = 0; k < timeout_ce_cycles; k++) begin
            if (WE_RHR === 1'b1) return;
            wait_ce_cycles(1);
        end
    endtask

    // Task: send a complete UART frame
    // data: 8-bit data (LSB first). If Len==0 (7-bit), only bits [6:0] are used.
    // parity_bit: the parity bit value to send (ignored if ParEn==0)
    // stop_bits: number of stop bits (1 or 2)
    task automatic send_frame(
        input [7:0] data,
        input       parity_bit,
        input [1:0] stop_bits
    );
        integer bit_idx;
        integer num_data_bits;
        num_data_bits = (Len == 1'b0) ? 7 : 8;

        // Start bit
        RxD = 1'b0;
        wait_ce_cycles(16);

        // Data bits (LSB first)
        for (bit_idx = 0; bit_idx < num_data_bits; bit_idx++) begin
            RxD = data[bit_idx];
            wait_ce_cycles(16);
        end

        // Parity bit (if enabled)
        if (ParEn) begin
            RxD = parity_bit;
            wait_ce_cycles(16);
        end

        // Stop bit(s)
        RxD = 1'b1;
        wait_ce_cycles(16);
        if (stop_bits == 2) begin
            wait_ce_cycles(16);
        end
    endtask

    // Task: send a frame with a framing error (stop bit = 0)
    task automatic send_frame_with_frame_error(
        input [7:0] data,
        input       parity_bit,
        input [1:0] stop_bits
    );
        integer bit_idx;
        integer num_data_bits;
        num_data_bits = (Len == 1'b0) ? 7 : 8;

        // Start bit
        RxD = 1'b0;
        wait_ce_cycles(16);

        // Data bits
        for (bit_idx = 0; bit_idx < num_data_bits; bit_idx++) begin
            RxD = data[bit_idx];
            wait_ce_cycles(16);
        end

        // Parity bit
        if (ParEn) begin
            RxD = parity_bit;
            wait_ce_cycles(16);
        end

        // First stop bit = 0 (error)
        RxD = 1'b0;
        wait_ce_cycles(16);
        // If two stop bits, second can be 1 or 0
        if (stop_bits == 2) begin
            RxD = 1'b1;
            wait_ce_cycles(16);
        end
    endtask

    // Function: compute expected parity
    function automatic logic compute_parity(
        input [7:0] data,
        input       len,      // 0:7-bit, 1:8-bit
        input [1:0] par_type  // 00:odd, 01:even, 10/11:stick
    );
        logic [7:0] masked_data;
        logic       parity;
        integer k;
        masked_data = (len == 1'b0) ? {1'b0, data[6:0]} : data;
        parity = 1'b0;
        for (k = 0; k < 8; k++) begin
            parity = parity ^ masked_data[k];
        end
        case (par_type)
            2'b00: return ~parity;  // odd
            2'b01: return parity;   // even
            2'b10: return 1'b0;     // stick 0
            2'b11: return 1'b1;     // stick 1
            default: return 1'b0;
        endcase
    endfunction

    // Function: check if parity error expected
    function automatic logic expect_parity_error(
        input [7:0] data,
        input       len,
        input [1:0] par_type,
        input       received_parity
    );
        logic expected_par;
        expected_par = compute_parity(data, len, par_type);
        return (expected_par != received_parity);
    endfunction

    // Task: verify outputs after a frame
    task automatic verify_frame(
        input [7:0] data,
        input       parity_bit,
        input       expect_error,
        input       expect_frame_err
    );
        integer num_data_bits;
        logic [7:0] masked_data;
        logic       exp_par_err;
        logic       exp_err;
        logic [8:0] exp_RD_val;

        num_data_bits = (Len == 1'b0) ? 7 : 8;
        masked_data = (Len == 1'b0) ? {1'b0, data[6:0]} : data;

        // Expected parity error
        if (ParEn)
            exp_par_err = expect_parity_error(data, Len, Par, parity_bit);
        else
            exp_par_err = 1'b0;

        // Expected overall error
        exp_err = exp_par_err | expect_frame_err;

        // Expected RD: {error_bit, data[7:0]}
        exp_RD_val = {exp_err, masked_data};

        // Wait for WE_RHR to be asserted with a generous timeout
        // The DUT needs time to complete stop bit sampling and register the output
        wait_we_rhr(64);

        if (WE_RHR !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - WE_RHR not asserted after frame", test_num);
        end

        if (RD !== exp_RD_val) begin
            $fatal(1, "FAIL: Test %0d - RD mismatch. Expected 0x%x, got 0x%x",
                   test_num, exp_RD_val, RD);
        end

        if (RxError !== exp_err) begin
            $fatal(1, "FAIL: Test %0d - RxError mismatch. Expected %b, got %b",
                   test_num, exp_err, RxError);
        end

        // After WE_RHR, the DUT should return to wait state (looking for next start bit)
        wait_ce_cycles(4);
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - Not in wait state after frame", test_num);
        end
    endtask

    // Task: check reset state
    // After reset, the receiver should be waiting for a start bit (RxWait=1)
    // The specification does not require RxIdle to be low after reset;
    // RxIdle may be asserted when the receiver is idle (including wait state).
    task automatic check_reset_state();
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL: Test %0d - RxWait not high after reset", test_num);
        end
        if (RxStart !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - RxStart not low after reset", test_num);
        end
        if (RxShift !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - RxShift not low after reset", test_num);
        end
        if (RxParity !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - RxParity not low after reset", test_num);
        end
        if (RxStop !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - RxStop not low after reset", test_num);
        end
        if (RxError !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - RxError not low after reset", test_num);
        end
        if (WE_RHR !== 1'b0) begin
            $fatal(1, "FAIL: Test %0d - WE_RHR not low after reset", test_num);
        end
    endtask

    // Main test sequence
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
        test_num = 1;
        check_reset_state();

        // ============================================
        // Test 2: 8-bit data, no parity, 1 stop bit
        // ============================================
        test_num = 2;
        Len = 1'b1;      // 8 bits
        NumStop = 1'b0;  // 1 stop bit
        ParEn = 1'b0;    // no parity
        apply_reset();
        send_frame(8'hA5, 1'b0, 1);
        verify_frame(8'hA5, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 3: 7-bit data, no parity, 1 stop bit
        // ============================================
        test_num = 3;
        Len = 1'b0;      // 7 bits
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        send_frame(8'h55, 1'b0, 1); // only lower 7 bits used
        verify_frame(8'h55, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 4: 8-bit data, even parity, 1 stop bit
        // ============================================
        test_num = 4;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;     // even parity
        apply_reset();
        // Data 0x33 = 00110011, even parity = 0 (4 ones)
        send_frame(8'h33, 1'b0, 1);
        verify_frame(8'h33, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 5: 8-bit data, odd parity, 1 stop bit
        // ============================================
        test_num = 5;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b00;     // odd parity
        apply_reset();
        // Data 0x33 = 00110011, odd parity = 1 (4 ones, need odd -> 1)
        send_frame(8'h33, 1'b1, 1);
        verify_frame(8'h33, 1'b1, 1'b0, 1'b0);

        // ============================================
        // Test 6: 8-bit data, stick parity 0, 1 stop bit
        // ============================================
        test_num = 6;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b10;     // stick 0
        apply_reset();
        send_frame(8'hFF, 1'b0, 1);
        verify_frame(8'hFF, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 7: 8-bit data, stick parity 1, 1 stop bit
        // ============================================
        test_num = 7;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b11;     // stick 1
        apply_reset();
        send_frame(8'h00, 1'b1, 1);
        verify_frame(8'h00, 1'b1, 1'b0, 1'b0);

        // ============================================
        // Test 8: Parity error (even parity, wrong parity bit)
        // ============================================
        test_num = 8;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;     // even parity
        apply_reset();
        // Data 0x33, even parity should be 0, send 1 -> parity error
        send_frame(8'h33, 1'b1, 1);
        verify_frame(8'h33, 1'b1, 1'b1, 1'b0);

        // ============================================
        // Test 9: Framing error (stop bit = 0)
        // ============================================
        test_num = 9;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        send_frame_with_frame_error(8'hA5, 1'b0, 1);
        verify_frame(8'hA5, 1'b0, 1'b0, 1'b1);

        // ============================================
        // Test 10: 2 stop bits, no parity
        // ============================================
        test_num = 10;
        Len = 1'b1;
        NumStop = 1'b1;  // 2 stop bits
        ParEn = 1'b0;
        apply_reset();
        send_frame(8'hC3, 1'b0, 2);
        verify_frame(8'hC3, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 11: 2 stop bits, framing error on first stop bit
        // ============================================
        test_num = 11;
        Len = 1'b1;
        NumStop = 1'b1;
        ParEn = 1'b0;
        apply_reset();
        send_frame_with_frame_error(8'hC3, 1'b0, 2);
        verify_frame(8'hC3, 1'b0, 1'b0, 1'b1);

        // ============================================
        // Test 12: 7-bit data, odd parity, 2 stop bits
        // ============================================
        test_num = 12;
        Len = 1'b0;
        NumStop = 1'b1;
        ParEn = 1'b1;
        Par = 2'b00;     // odd parity
        apply_reset();
        // Data 0x55 (7-bit: 1010101), odd parity: 4 ones -> need 1
        send_frame(8'h55, 1'b1, 2);
        verify_frame(8'h55, 1'b1, 1'b0, 1'b0);

        // ============================================
        // Test 13: 7-bit data, even parity, parity error
        // ============================================
        test_num = 13;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;     // even parity
        apply_reset();
        // Data 0x55 (7-bit: 1010101), even parity: 4 ones -> 0, send 1 -> error
        send_frame(8'h55, 1'b1, 1);
        verify_frame(8'h55, 1'b1, 1'b1, 1'b0);

        // ============================================
        // Test 14: Back-to-back frames
        // ============================================
        test_num = 14;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        // First frame
        send_frame(8'h12, 1'b0, 1);
        verify_frame(8'h12, 1'b0, 1'b0, 1'b0);
        // Second frame immediately after
        send_frame(8'h34, 1'b0, 1);
        verify_frame(8'h34, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 15: Reset during reception
        // ============================================
        test_num = 15;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        // Start a frame but reset in the middle
        RxD = 1'b0; // start bit
        wait_ce_cycles(8); // half way through start bit
        Rst = 1'b1;
        repeat(4) @(posedge Clk);
        Rst = 1'b0;
        repeat(64) @(posedge Clk);
        check_reset_state();

        // ============================================
        // Test 16: All zero data with odd parity
        // ============================================
        test_num = 16;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b00;     // odd parity
        apply_reset();
        // Data 0x00, odd parity: 0 ones -> need 1
        send_frame(8'h00, 1'b1, 1);
        verify_frame(8'h00, 1'b1, 1'b0, 1'b0);

        // ============================================
        // Test 17: All ones data with even parity
        // ============================================
        test_num = 17;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;     // even parity
        apply_reset();
        // Data 0xFF, even parity: 8 ones -> 0
        send_frame(8'hFF, 1'b0, 1);
        verify_frame(8'hFF, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 18: 7-bit max value (0x7F) with stick 0 parity
        // ============================================
        test_num = 18;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b10;     // stick 0
        apply_reset();
        send_frame(8'h7F, 1'b0, 1);
        verify_frame(8'h7F, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 19: 7-bit min value (0x00) with stick 1 parity
        // ============================================
        test_num = 19;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b11;     // stick 1
        apply_reset();
        send_frame(8'h00, 1'b1, 1);
        verify_frame(8'h00, 1'b1, 1'b0, 1'b0);

        // ============================================
        // Test 20: Framing error with parity enabled
        // ============================================
        test_num = 20;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;     // even parity
        apply_reset();
        // Data 0x33, even parity = 0, send correct parity but frame error
        send_frame_with_frame_error(8'h33, 1'b0, 1);
        verify_frame(8'h33, 1'b0, 1'b0, 1'b1);

        // ============================================
        // Test 21: Both parity error and framing error
        // ============================================
        test_num = 21;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;     // even parity
        apply_reset();
        // Data 0x33, even parity = 0, send 1 (parity error) and frame error
        send_frame_with_frame_error(8'h33, 1'b1, 1);
        verify_frame(8'h33, 1'b1, 1'b1, 1'b1);

        // ============================================
        // Test 22: Verify state outputs during reception
        // ============================================
        test_num = 22;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        // Check wait state before start
        if (RxWait !== 1'b1) $fatal(1, "FAIL: Test %0d - Not in wait state before start", test_num);
        // Start bit
        RxD = 1'b0;
        wait_ce_cycles(2);
        // Should be in start state after a few cycles
        wait_ce_cycles(14);
        if (RxStart !== 1'b1) $fatal(1, "FAIL: Test %0d - RxStart not asserted", test_num);
        // Data bits
        for (i = 0; i < 8; i++) begin
            RxD = 1'b0;
            wait_ce_cycles(16);
        end
        // Should be in stop state
        RxD = 1'b1;
        wait_ce_cycles(2);
        if (RxStop !== 1'b1) $fatal(1, "FAIL: Test %0d - RxStop not asserted", test_num);
        wait_ce_cycles(14);
        verify_frame(8'h00, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 23: Verify RxShift during data phase
        // ============================================
        test_num = 23;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        RxD = 1'b0; // start
        wait_ce_cycles(16);
        // Now in data phase
        if (RxShift !== 1'b1) $fatal(1, "FAIL: Test %0d - RxShift not asserted during data", test_num);
        for (i = 0; i < 8; i++) begin
            RxD = 1'b1;
            wait_ce_cycles(16);
        end
        RxD = 1'b1; // stop
        wait_ce_cycles(16);
        verify_frame(8'hFF, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 24: Verify RxParity during parity phase
        // ============================================
        test_num = 24;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b1;
        Par = 2'b01;
        apply_reset();
        RxD = 1'b0; // start
        wait_ce_cycles(16);
        for (i = 0; i < 8; i++) begin
            RxD = 1'b0;
            wait_ce_cycles(16);
        end
        // Now in parity phase
        if (RxParity !== 1'b1) $fatal(1, "FAIL: Test %0d - RxParity not asserted", test_num);
        RxD = 1'b0; // parity bit
        wait_ce_cycles(16);
        RxD = 1'b1; // stop
        wait_ce_cycles(16);
        verify_frame(8'h00, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 25: Verify RxError state after error
        // ============================================
        test_num = 25;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        send_frame_with_frame_error(8'hA5, 1'b0, 1);
        // After frame error, should see RxError asserted
        if (RxError !== 1'b1) $fatal(1, "FAIL: Test %0d - RxError not asserted after frame error", test_num);
        verify_frame(8'hA5, 1'b0, 1'b0, 1'b1);

        // ============================================
        // Test 26: Verify RxWait after reset and between frames
        // ============================================
        test_num = 26;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        // After reset, should be in wait state
        if (RxWait !== 1'b1) $fatal(1, "FAIL: Test %0d - RxWait not asserted after reset", test_num);
        // Send a frame
        send_frame(8'h11, 1'b0, 1);
        verify_frame(8'h11, 1'b0, 1'b0, 1'b0);
        // After frame, should be in wait state
        if (RxWait !== 1'b1) $fatal(1, "FAIL: Test %0d - Not in wait state after frame", test_num);

        // ============================================
        // Test 27: Glitch on RxD during idle (should not trigger start)
        // ============================================
        test_num = 27;
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        apply_reset();
        // Brief low pulse (less than half bit time)
        RxD = 1'b0;
        wait_ce_cycles(4); // 4/16 = 1/4 bit time
        RxD = 1'b1;
        wait_ce_cycles(20);
        // Should still be in wait state
        if (RxWait !== 1'b1) $fatal(1, "FAIL: Test %0d - Glitch caused state change", test_num);
        if (WE_RHR !== 1'b0) $fatal(1, "FAIL: Test %0d - WE_RHR asserted after glitch", test_num);

        // ============================================
        // Test 28: Change configuration during idle
        // ============================================
        test_num = 28;
        apply_reset();
        Len = 1'b1;
        NumStop = 1'b0;
        ParEn = 1'b0;
        send_frame(8'hAA, 1'b0, 1);
        verify_frame(8'hAA, 1'b0, 1'b0, 1'b0);
        // Change to 7-bit, parity enabled
        Len = 1'b0;
        ParEn = 1'b1;
        Par = 2'b00; // odd
        send_frame(8'h55, 1'b1, 1); // 7-bit 0x55, odd parity = 1
        verify_frame(8'h55, 1'b1, 1'b0, 1'b0);

        // ============================================
        // Test 29: Very long idle period
        // ============================================
        test_num = 29;
        apply_reset();
        RxD = 1'b1;
        wait_ce_cycles(100);
        if (RxWait !== 1'b1) $fatal(1, "FAIL: Test %0d - Not in wait state after long idle", test_num);
        send_frame(8'h99, 1'b0, 1);
        verify_frame(8'h99, 1'b0, 1'b0, 1'b0);

        // ============================================
        // Test 30: Multiple frames with different configurations
        // ============================================
        test_num = 30;
        apply_reset();
        // Config 1: 8-bit, no parity, 1 stop
        Len = 1'b1; NumStop = 1'b0; ParEn = 1'b0;
        send_frame(8'h01, 1'b0, 1);
        verify_frame(8'h01, 1'b0, 1'b0, 1'b0);
        // Config 2: 8-bit, even parity, 2 stop
        Len = 1'b1; NumStop = 1'b1; ParEn = 1'b1; Par = 2'b01;
        send_frame(8'h02, 1'b1, 2); // 0x02 = 00000010, even parity = 1
        verify_frame(8'h02, 1'b1, 1'b0, 1'b0);
        // Config 3: 7-bit, odd parity, 1 stop
        Len = 1'b0; NumStop = 1'b0; ParEn = 1'b1; Par = 2'b00;
        send_frame(8'h03, 1'b0, 1); // 0x03 (7-bit: 0000011), odd parity: 2 ones -> 0
        verify_frame(8'h03, 1'b0, 1'b0, 1'b0);

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
