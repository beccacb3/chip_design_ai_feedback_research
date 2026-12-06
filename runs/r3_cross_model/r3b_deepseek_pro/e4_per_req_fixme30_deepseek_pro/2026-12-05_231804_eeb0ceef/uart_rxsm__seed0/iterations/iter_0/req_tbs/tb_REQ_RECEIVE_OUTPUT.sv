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

    // Clock generation: period 10 time units
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
        Rst    = 1'b1;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;  // idle line high
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to wait for a specific state output to be asserted
    task automatic wait_for_state(output wire state_signal);
        while (state_signal !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // Task to send a complete UART frame and verify RD/WE_RHR
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_en: 0 or 1
    // parity_type: 2'b00 odd, 2'b01 even, 2'b10/2'b11 stick
    // num_stop: 0 for 1 stop, 1 for 2 stop
    // expected_data: 8-bit expected data value (without error bit)
    // expected_error: 1 if error bit expected in RD[8], 0 otherwise
    // expect_we: 1 if WE_RHR pulse expected, 0 otherwise
    task automatic send_frame_and_check(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       num_stop,
        input [7:0] expected_data,
        input       expected_error,
        input       expect_we
    );
        reg [8:0] captured_rd;
        reg       we_seen;
        reg       calc_parity;
        reg       stick_parity_val;
        integer   i;
        reg [7:0] data_to_send;
        reg       parity_bit;
        reg [7:0] shift_data;

        // Configure DUT
        Len     = (data_bits == 8) ? 1'b1 : 1'b0;
        NumStop = num_stop;
        ParEn   = parity_en;
        Par     = parity_type;

        // Wait until idle
        wait_for_state(RxIdle);

        // Start bit
        RxD = 1'b0;
        // Wait for start detection
        wait_for_state(RxStart);
        // Now we are in start state, need to provide CE_16x pulses to advance
        // The DUT uses CE_16x to sample. We'll drive CE_16x high for one cycle
        // at appropriate times to simulate 16x oversampling.
        // According to typical UART RXSM, the state machine advances on CE_16x.
        // We'll pulse CE_16x to move through states.

        // After start bit detected, we need to shift data bits.
        // Move to shift state
        repeat(2) begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end
        wait_for_state(RxShift);

        // Send data bits LSB first
        data_to_send = data_bits;
        for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
            RxD = data_to_send[0];
            data_to_send = data_to_send >> 1;
            // Pulse CE_16x to shift
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            // Wait a bit for state to potentially change
            repeat(1) @(posedge Clk);
        end

        // After data bits, if parity enabled, send parity bit
        if (parity_en) begin
            wait_for_state(RxParity);
            // Calculate parity
            calc_parity = ^data_bits;
            case (parity_type)
                2'b00: parity_bit = ~calc_parity; // odd parity
                2'b01: parity_bit = calc_parity;  // even parity
                2'b10: parity_bit = 1'b1;         // stick parity mark
                2'b11: parity_bit = 1'b0;         // stick parity space
                default: parity_bit = 1'b0;
            endcase
            RxD = parity_bit;
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);
        end

        // Stop bits
        wait_for_state(RxStop);
        // Send first stop bit (always 1)
        RxD = 1'b1;
        @(posedge Clk);
        CE_16x = 1'b1;
        @(posedge Clk);
        CE_16x = 1'b0;
        repeat(1) @(posedge Clk);

        if (num_stop) begin
            // Second stop bit
            RxD = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);
        end

        // Now check for WE_RHR pulse
        we_seen = 1'b0;
        captured_rd = 9'b0;
        // Wait a few cycles to capture WE_RHR
        repeat(10) begin
            @(posedge Clk);
            if (WE_RHR) begin
                we_seen = 1'b1;
                captured_rd = RD;
            end
        end

        if (expect_we) begin
            if (!we_seen) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected WE_RHR pulse but none seen");
            end
            // Check data
            if (captured_rd[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch. Expected: %h, Got: %h",
                       expected_data, captured_rd[7:0]);
            end
            // Check error bit
            if (captured_rd[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD error bit mismatch. Expected: %b, Got: %b",
                       expected_error, captured_rd[8]);
            end
        end else begin
            if (we_seen) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Unexpected WE_RHR pulse seen");
            end
        end

        // Return to idle line
        RxD = 1'b1;
        // Wait for idle
        wait_for_state(RxIdle);
    endtask

    // Test procedure
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        CE_16x = 1'b0;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        RxD = 1'b1;

        apply_reset();

        // ============================================
        // Scenario: output_enabled
        // Normal reception with valid data, WE_RHR should pulse
        // ============================================
        $display("Test: output_enabled - 8 data bits, no parity, 1 stop bit");
        send_frame_and_check(
            .data_bits(8'hA5),
            .parity_en(1'b0),
            .parity_type(2'b00),
            .num_stop(1'b0),
            .expected_data(8'hA5),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        $display("Test: output_enabled - 7 data bits, no parity, 1 stop bit");
        send_frame_and_check(
            .data_bits(8'h55),  // only lower 7 bits used
            .parity_en(1'b0),
            .parity_type(2'b00),
            .num_stop(1'b0),
            .expected_data(8'h55),  // DUT likely stores 7 bits in lower bits
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        // ============================================
        // Scenario: output_disabled
        // When error occurs, WE_RHR should not pulse (or error handling)
        // Actually spec says: "Transfer received parallel data and the error bit to RD and indicate availability through WE_RHR."
        // Error cases: parity error or framing error should set error bit and still pulse WE_RHR?
        // Let's check: The spec says "RD: Received data (9 bits). The 8-bit data received plus an error bit."
        // "WE_RHR: Write enable for the receiver holding register. Indicates valid data is available."
        // "RxError: Indicates a reception error (parity or framing)."
        // Typically UART receivers still output data on error but set error flag.
        // We'll test both: error case should still output with error bit set.
        // But "output_disabled" scenario might mean when no valid frame, WE_RHR not asserted.
        // Let's test a framing error (bad stop bit) and see if WE_RHR still pulses.
        // We'll also test a case where no start bit detected - WE_RHR should not pulse.
        // ============================================
        $display("Test: output_disabled - no start bit, WE_RHR should not pulse");
        // Stay idle, no start bit
        RxD = 1'b1;
        repeat(50) @(posedge Clk);
        if (WE_RHR) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted when no frame received");
        end

        // ============================================
        // Scenario: valid_output_zero
        // Send all zeros data
        // ============================================
        $display("Test: valid_output_zero - 8 data bits all zero");
        send_frame_and_check(
            .data_bits(8'h00),
            .parity_en(1'b0),
            .parity_type(2'b00),
            .num_stop(1'b0),
            .expected_data(8'h00),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        // ============================================
        // Scenario: valid_output_nonzero
        // Already covered with 0xA5, but test more patterns
        // ============================================
        $display("Test: valid_output_nonzero - 8 data bits 0xFF");
        send_frame_and_check(
            .data_bits(8'hFF),
            .parity_en(1'b0),
            .parity_type(2'b00),
            .num_stop(1'b0),
            .expected_data(8'hFF),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        $display("Test: valid_output_nonzero - 8 data bits 0x12 with even parity");
        send_frame_and_check(
            .data_bits(8'h12),
            .parity_en(1'b1),
            .parity_type(2'b01), // even parity
            .num_stop(1'b0),
            .expected_data(8'h12),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        $display("Test: valid_output_nonzero - 8 data bits 0x12 with odd parity");
        send_frame_and_check(
            .data_bits(8'h12),
            .parity_en(1'b1),
            .parity_type(2'b00), // odd parity
            .num_stop(1'b0),
            .expected_data(8'h12),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        // ============================================
        // Scenario: error_output_enabled
        // Parity error and framing error should set error bit in RD[8]
        // ============================================
        $display("Test: error_output_enabled - parity error (send wrong parity)");
        // Send data 0x12 with even parity enabled, but send odd parity bit
        // This should cause parity error
        begin
            reg [7:0] data_bits;
            reg       parity_en;
            reg [1:0] parity_type;
            reg       num_stop;
            reg [7:0] expected_data;
            reg       expected_error;
            reg       expect_we;
            reg       calc_parity;
            reg       wrong_parity_bit;
            integer   i;
            reg [7:0] data_to_send;
            reg       we_seen;
            reg [8:0] captured_rd;

            data_bits = 8'h12;
            parity_en = 1'b1;
            parity_type = 2'b01; // even parity
            num_stop = 1'b0;
            expected_data = 8'h12;
            expected_error = 1'b1; // expect error
            expect_we = 1'b1; // WE_RHR should still pulse with error

            Len     = 1'b1; // 8 bits
            NumStop = num_stop;
            ParEn   = parity_en;
            Par     = parity_type;

            wait_for_state(RxIdle);

            // Start bit
            RxD = 1'b0;
            wait_for_state(RxStart);
            repeat(2) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
            wait_for_state(RxShift);

            // Send data bits
            data_to_send = data_bits;
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
                repeat(1) @(posedge Clk);
            end

            // Parity state - send wrong parity
            wait_for_state(RxParity);
            calc_parity = ^data_bits;
            // Correct even parity would be calc_parity, send opposite
            wrong_parity_bit = ~calc_parity;
            RxD = wrong_parity_bit;
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);

            // Stop bit
            wait_for_state(RxStop);
            RxD = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);

            // Check WE_RHR
            we_seen = 1'b0;
            captured_rd = 9'b0;
            repeat(10) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    we_seen = 1'b1;
                    captured_rd = RD;
                end
            end

            if (!we_seen) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected WE_RHR on parity error");
            end
            if (captured_rd[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch on parity error. Expected: %h, Got: %h",
                       expected_data, captured_rd[7:0]);
            end
            if (captured_rd[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD error bit not set on parity error. Expected: %b, Got: %b",
                       expected_error, captured_rd[8]);
            end

            // Return to idle
            RxD = 1'b1;
            wait_for_state(RxIdle);
        end

        $display("Test: error_output_enabled - framing error (bad stop bit)");
        // Send frame with bad stop bit (0 instead of 1)
        begin
            reg [7:0] data_bits;
            reg       parity_en;
            reg [1:0] parity_type;
            reg       num_stop;
            reg [7:0] expected_data;
            reg       expected_error;
            reg       expect_we;
            integer   i;
            reg [7:0] data_to_send;
            reg       we_seen;
            reg [8:0] captured_rd;

            data_bits = 8'h33;
            parity_en = 1'b0;
            parity_type = 2'b00;
            num_stop = 1'b0;
            expected_data = 8'h33;
            expected_error = 1'b1; // framing error
            expect_we = 1'b1;

            Len     = 1'b1;
            NumStop = num_stop;
            ParEn   = parity_en;
            Par     = parity_type;

            wait_for_state(RxIdle);

            // Start bit
            RxD = 1'b0;
            wait_for_state(RxStart);
            repeat(2) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
            wait_for_state(RxShift);

            // Send data bits
            data_to_send = data_bits;
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
                repeat(1) @(posedge Clk);
            end

            // Stop bit - send 0 instead of 1
            wait_for_state(RxStop);
            RxD = 1'b0; // bad stop bit
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);

            // Check WE_RHR
            we_seen = 1'b0;
            captured_rd = 9'b0;
            repeat(10) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    we_seen = 1'b1;
                    captured_rd = RD;
                end
            end

            if (!we_seen) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected WE_RHR on framing error");
            end
            if (captured_rd[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch on framing error. Expected: %h, Got: %h",
                       expected_data, captured_rd[7:0]);
            end
            if (captured_rd[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD error bit not set on framing error. Expected: %b, Got: %b",
                       expected_error, captured_rd[8]);
            end

            // Return to idle
            RxD = 1'b1;
            wait_for_state(RxIdle);
        end

        // Test with 2 stop bits, second stop bit bad
        $display("Test: error_output_enabled - framing error with 2 stop bits (second bad)");
        begin
            reg [7:0] data_bits;
            reg       parity_en;
            reg [1:0] parity_type;
            reg       num_stop;
            reg [7:0] expected_data;
            reg       expected_error;
            reg       expect_we;
            integer   i;
            reg [7:0] data_to_send;
            reg       we_seen;
            reg [8:0] captured_rd;

            data_bits = 8'h77;
            parity_en = 1'b0;
            parity_type = 2'b00;
            num_stop = 1'b1; // 2 stop bits
            expected_data = 8'h77;
            expected_error = 1'b1;
            expect_we = 1'b1;

            Len     = 1'b1;
            NumStop = num_stop;
            ParEn   = parity_en;
            Par     = parity_type;

            wait_for_state(RxIdle);

            // Start bit
            RxD = 1'b0;
            wait_for_state(RxStart);
            repeat(2) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
            wait_for_state(RxShift);

            // Send data bits
            data_to_send = data_bits;
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
                repeat(1) @(posedge Clk);
            end

            // First stop bit good
            wait_for_state(RxStop);
            RxD = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);

            // Second stop bit bad
            RxD = 1'b0;
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
            repeat(1) @(posedge Clk);

            // Check WE_RHR
            we_seen = 1'b0;
            captured_rd = 9'b0;
            repeat(10) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    we_seen = 1'b1;
                    captured_rd = RD;
                end
            end

            if (!we_seen) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Expected WE_RHR on second stop bit framing error");
            end
            if (captured_rd[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch on 2-stop framing error. Expected: %h, Got: %h",
                       expected_data, captured_rd[7:0]);
            end
            if (captured_rd[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD error bit not set on 2-stop framing error. Expected: %b, Got: %b",
                       expected_error, captured_rd[8]);
            end

            // Return to idle
            RxD = 1'b1;
            wait_for_state(RxIdle);
        end

        // Test stick parity
        $display("Test: valid_output_nonzero - stick parity mark (Par=10)");
        send_frame_and_check(
            .data_bits(8'h55),
            .parity_en(1'b1),
            .parity_type(2'b10), // stick mark
            .num_stop(1'b0),
            .expected_data(8'h55),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        $display("Test: valid_output_nonzero - stick parity space (Par=11)");
        send_frame_and_check(
            .data_bits(8'h55),
            .parity_en(1'b1),
            .parity_type(2'b11), // stick space
            .num_stop(1'b0),
            .expected_data(8'h55),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        // Test 7-bit data with parity
        $display("Test: valid_output_nonzero - 7 data bits with even parity");
        send_frame_and_check(
            .data_bits(8'h55), // only 7 bits used: 0x55 & 0x7F = 0x55
            .parity_en(1'b1),
            .parity_type(2'b01), // even
            .num_stop(1'b0),
            .expected_data(8'h55),
            .expected_error(1'b0),
            .expect_we(1'b1)
        );

        // All tests passed
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

endmodule
