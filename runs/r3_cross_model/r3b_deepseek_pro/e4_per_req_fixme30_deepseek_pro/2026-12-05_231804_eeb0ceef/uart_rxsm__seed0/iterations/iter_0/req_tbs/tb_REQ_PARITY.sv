module tb_REQ_PARITY;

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

    // Helper: compute parity for a given data byte and parity type
    // Par[1:0]: 00=odd, 01=even, 10=stick zero, 11=stick one
    function automatic bit compute_parity_bit(input [7:0] data, input [1:0] par_mode);
        bit parity;
        parity = ^data;  // XOR reduction: 1 if odd number of ones
        case (par_mode)
            2'b00: compute_parity_bit = ~parity;  // odd parity
            2'b01: compute_parity_bit =  parity;  // even parity
            2'b10: compute_parity_bit = 1'b0;     // stick zero
            2'b11: compute_parity_bit = 1'b1;     // stick one
            default: compute_parity_bit = 1'bx;
        endcase
    endfunction

    // Helper: check if parity error should occur
    function automatic bit check_parity_error(input [7:0] data, input bit received_parity, input [1:0] par_mode);
        bit expected_parity;
        expected_parity = compute_parity_bit(data, par_mode);
        return (received_parity != expected_parity);
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE_16x <= 1'b0;
        RxD <= 1'b1;  // idle line
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: send a complete UART frame and check results
    // data_byte: 8-bit data to send (LSB first)
    // len_mode: 0 for 7 bits, 1 for 8 bits
    // num_stop: 0 for 1 stop bit, 1 for 2 stop bits
    // par_en: 1 to include parity bit
    // par_mode: parity type
    // inject_parity_error: if 1, flip the parity bit to cause error
    // inject_frame_error: if 1, make stop bit(s) zero to cause frame error
    // expect_error: 1 if we expect RxError to be asserted at the end
    task automatic send_frame_and_check(
        input [7:0] data_byte,
        input       len_mode,
        input       num_stop,
        input       par_en,
        input [1:0] par_mode,
        input       inject_parity_error,
        input       inject_frame_error,
        input       expect_error
    );
        int num_data_bits;
        int total_bits;
        bit parity_bit;
        bit [7:0] expected_data;
        bit [8:0] expected_RD;
        int i;
        bit frame_error_expected;
        bit parity_error_expected;

        // Determine number of data bits
        num_data_bits = len_mode ? 8 : 7;

        // Mask data to actual length
        if (len_mode)
            expected_data = data_byte;
        else
            expected_data = data_byte & 8'h7F;

        // Compute parity bit
        parity_bit = compute_parity_bit(expected_data, par_mode);
        if (inject_parity_error)
            parity_bit = ~parity_bit;

        // Expected error flags
        parity_error_expected = 1'b0;
        frame_error_expected = 1'b0;
        if (par_en && inject_parity_error)
            parity_error_expected = 1'b1;
        if (inject_frame_error)
            frame_error_expected = 1'b1;

        // Expected RD value: {error_flag, data[7:0]}
        // error_flag is 1 if any error (parity or frame)
        expected_RD = { (parity_error_expected || frame_error_expected) ? 1'b1 : 1'b0, expected_data };

        // Configure DUT
        Len <= len_mode;
        NumStop <= num_stop;
        ParEn <= par_en;
        Par <= par_mode;

        // Wait for idle state
        // After reset or previous frame, DUT should be in idle/wait
        // We'll wait until RxWait is asserted
        while (!RxWait) @(posedge Clk);

        // Send start bit (low)
        RxD <= 1'b0;
        // Wait for 16 CE_16x cycles (one bit period)
        // We'll drive CE_16x high for one cycle every 16 clocks to simulate baud rate
        // Actually, we need to pulse CE_16x 16 times per bit
        // Simpler: we'll just use CE_16x as a clock enable that is high for one cycle
        // every bit period. We'll generate it ourselves.
        // For each bit, we'll pulse CE_16x 16 times, but the DUT samples on CE_16x.
        // Let's create a proper CE_16x generation.

        // We'll handle CE_16x generation in the testbench.
        // For each bit, we need 16 CE_16x pulses.
        // We'll create a task to send one bit with proper timing.

        // Send start bit
        send_bit_with_timing(1'b0);

        // Send data bits LSB first
        for (i = 0; i < num_data_bits; i++) begin
            send_bit_with_timing(expected_data[i]);
        end

        // Send parity bit if enabled
        if (par_en) begin
            send_bit_with_timing(parity_bit);
        end

        // Send stop bit(s)
        if (inject_frame_error) begin
            // Send bad stop bit (0 instead of 1)
            send_bit_with_timing(1'b0);
            if (num_stop == 1'b1) begin
                // For 2 stop bits, send second one also bad or good?
                // Specification says check for correct number of stop bits.
                // We'll send second stop bit as 0 as well to ensure frame error.
                send_bit_with_timing(1'b0);
            end
        end else begin
            send_bit_with_timing(1'b1);
            if (num_stop == 1'b1) begin
                send_bit_with_timing(1'b1);
            end
        end

        // After frame, wait for WE_RHR or error
        // Wait for WE_RHR to be asserted (or timeout)
        repeat (200) begin
            @(posedge Clk);
            if (WE_RHR) break;
        end

        // Check results
        if (!WE_RHR) begin
            $fatal(1, "FAIL: [REQ_PARITY] WE_RHR not asserted after frame");
        end

        // Check RD value
        if (RD !== expected_RD) begin
            $fatal(1, "FAIL: [REQ_PARITY] RD mismatch. Expected %b, got %b", expected_RD, RD);
        end

        // Check RxError
        if (expect_error) begin
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_PARITY] Expected RxError but not asserted");
            end
        end else begin
            if (RxError) begin
                $fatal(1, "FAIL: [REQ_PARITY] Unexpected RxError asserted");
            end
        end

        // Wait for DUT to return to idle
        while (!RxWait) @(posedge Clk);
    endtask

    // Task: send one bit with proper CE_16x timing
    // The DUT expects CE_16x to be pulsed 16 times per bit period.
    // We'll generate 16 CE_16x pulses, each one clock cycle wide,
    // with one clock cycle gap between them (or continuous?).
    // Typical UART: CE_16x is high for one cycle every 16 cycles of the baud rate.
    // But here we just need to provide 16 CE_16x pulses per bit.
    // We'll do: for each bit, pulse CE_16x 16 times, each pulse one clock wide,
    // with one clock low between pulses. Total 32 clocks per bit.
    task automatic send_bit_with_timing(input bit value);
        int j;
        RxD <= value;
        for (j = 0; j < 16; j++) begin
            @(posedge Clk);
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
        end
    endtask

    // Test data
    reg [7:0] test_data;
    integer test_idx;

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE_16x = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;

        // Apply reset
        apply_reset();

        // Wait for idle
        while (!RxWait) @(posedge Clk);

        // ============================================
        // Test 1: Parity disabled (ParEn=0)
        // ============================================
        $display("Test 1: Parity disabled");
        ParEn = 1'b0;
        Par = 2'b00;  // don't care
        Len = 1'b1;   // 8 bits
        NumStop = 1'b0; // 1 stop bit

        test_data = 8'hA5; // 10100101
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        test_data = 8'hFF;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        test_data = 8'h00;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // 7-bit mode, parity disabled
        Len = 1'b0;
        test_data = 8'h55; // only lower 7 bits: 1010101
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: Odd parity mode (Par=00)
        // ============================================
        $display("Test 2: Odd parity mode");
        ParEn = 1'b1;
        Par = 2'b00; // odd parity
        Len = 1'b1;  // 8 bits
        NumStop = 1'b0;

        // Data with even number of ones -> parity bit should be 1 (to make odd total)
        test_data = 8'b00000000; // 0 ones -> even -> parity=1
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // Data with odd number of ones -> parity bit should be 0
        test_data = 8'b00000001; // 1 one -> odd -> parity=0
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // Another test
        test_data = 8'b11111111; // 8 ones -> even -> parity=1
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // 7-bit mode
        Len = 1'b0;
        test_data = 8'b01111111; // 7 ones -> odd -> parity=0
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        test_data = 8'b00000000; // 0 ones -> even -> parity=1
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Even parity mode (Par=01)
        // ============================================
        $display("Test 3: Even parity mode");
        ParEn = 1'b1;
        Par = 2'b01; // even parity
        Len = 1'b1;  // 8 bits
        NumStop = 1'b0;

        // Data with even number of ones -> parity bit should be 0
        test_data = 8'b00000000; // 0 ones -> even -> parity=0
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0);

        // Data with odd number of ones -> parity bit should be 1
        test_data = 8'b00000001; // 1 one -> odd -> parity=1
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0);

        // 7-bit mode
        Len = 1'b0;
        test_data = 8'b01111111; // 7 ones -> odd -> parity=1
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0);

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Stick parity mode zero (Par=10)
        // ============================================
        $display("Test 4: Stick parity mode zero");
        ParEn = 1'b1;
        Par = 2'b10; // stick zero
        Len = 1'b1;  // 8 bits
        NumStop = 1'b0;

        // Parity bit should always be 0
        test_data = 8'hA5;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b10, 1'b0, 1'b0, 1'b0);

        test_data = 8'hFF;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b10, 1'b0, 1'b0, 1'b0);

        // 7-bit mode
        Len = 1'b0;
        test_data = 8'h55;
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b10, 1'b0, 1'b0, 1'b0);

        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Stick parity mode one (Par=11)
        // ============================================
        $display("Test 5: Stick parity mode one");
        ParEn = 1'b1;
        Par = 2'b11; // stick one
        Len = 1'b1;  // 8 bits
        NumStop = 1'b0;

        // Parity bit should always be 1
        test_data = 8'hA5;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b11, 1'b0, 1'b0, 1'b0);

        test_data = 8'h00;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b11, 1'b0, 1'b0, 1'b0);

        // 7-bit mode
        Len = 1'b0;
        test_data = 8'h7F;
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b11, 1'b0, 1'b0, 1'b0);

        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Parity error detection
        // ============================================
        $display("Test 6: Parity error detection");

        // Odd parity mode, inject parity error
        ParEn = 1'b1;
        Par = 2'b00; // odd parity
        Len = 1'b1;  // 8 bits
        NumStop = 1'b0;

        test_data = 8'hA5; // 4 ones -> even -> correct parity=1, we'll inject error (send 0)
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b00, 1'b1, 1'b0, 1'b1);

        // Even parity mode, inject parity error
        Par = 2'b01; // even parity
        test_data = 8'hA5; // 4 ones -> even -> correct parity=0, inject error (send 1)
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b01, 1'b1, 1'b0, 1'b1);

        // Stick zero mode, inject parity error (send 1 instead of 0)
        Par = 2'b10;
        test_data = 8'hA5;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b10, 1'b1, 1'b0, 1'b1);

        // Stick one mode, inject parity error (send 0 instead of 1)
        Par = 2'b11;
        test_data = 8'hA5;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b11, 1'b1, 1'b0, 1'b1);

        // 7-bit mode parity error
        Len = 1'b0;
        Par = 2'b00; // odd parity
        test_data = 8'h55; // 4 ones in lower 7 bits -> even -> correct parity=1, inject error
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b00, 1'b1, 1'b0, 1'b1);

        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Parity no error (explicitly verify no false errors)
        // ============================================
        $display("Test 7: Parity no error verification");

        // Odd parity, correct parity bit
        ParEn = 1'b1;
        Par = 2'b00;
        Len = 1'b1;
        NumStop = 1'b0;

        test_data = 8'h00; // 0 ones -> even -> parity=1
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        test_data = 8'h01; // 1 one -> odd -> parity=0
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // Even parity, correct parity bit
        Par = 2'b01;
        test_data = 8'h00; // 0 ones -> even -> parity=0
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0);

        test_data = 8'h01; // 1 one -> odd -> parity=1
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0);

        // Stick zero, correct parity
        Par = 2'b10;
        test_data = 8'hFF;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b10, 1'b0, 1'b0, 1'b0);

        // Stick one, correct parity
        Par = 2'b11;
        test_data = 8'h00;
        send_frame_and_check(test_data, 1'b1, 1'b0, 1'b1, 2'b11, 1'b0, 1'b0, 1'b0);

        // 7-bit mode, no error
        Len = 1'b0;
        Par = 2'b00;
        test_data = 8'h7F; // 7 ones -> odd -> parity=0
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        Par = 2'b01;
        test_data = 8'h7F; // 7 ones -> odd -> parity=1
        send_frame_and_check(test_data, 1'b0, 1'b0, 1'b1, 2'b01, 1'b0, 1'b0, 1'b0);

        $display("Test 7 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PARITY]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_PARITY] Timeout - simulation did not complete");
    end

endmodule
