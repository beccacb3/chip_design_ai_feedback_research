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

    // Number of CE_16x pulses per bit period (must be enough for DUT's BCnt to reach terminal count)
    localparam integer CE_PULSES_PER_BIT = 16;

    // Task to apply reset
    task automatic apply_reset;
        begin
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
        end
    endtask

    // Task to wait for a specific state output to be asserted
    task automatic wait_for_state;
        input integer state_id;
        // state_id: 0=RxIdle, 1=RxStart, 2=RxShift, 3=RxParity, 4=RxStop
        begin
            case (state_id)
                0: while (RxIdle !== 1'b1) @(posedge Clk);
                1: while (RxStart !== 1'b1) @(posedge Clk);
                2: while (RxShift !== 1'b1) @(posedge Clk);
                3: while (RxParity !== 1'b1) @(posedge Clk);
                4: while (RxStop !== 1'b1) @(posedge Clk);
                default: $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Invalid state_id in wait_for_state");
            endcase
        end
    endtask

    // Task to send multiple CE_16x pulses while keeping RxD stable
    task automatic send_bit_period;
        input bit value;
        integer p;
        begin
            RxD = value;
            for (p = 0; p < CE_PULSES_PER_BIT; p = p + 1) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end
    endtask

    // Task to send a complete UART frame and verify RD/WE_RHR
    task automatic send_frame_and_check;
        input [7:0] data_bits;
        input       parity_en;
        input [1:0] parity_type;
        input       num_stop;
        input [7:0] expected_data;
        input       expected_error;
        input       expect_we;
        reg [8:0]   captured_rd;
        reg         we_seen;
        reg         calc_parity;
        reg         parity_bit;
        integer     i;
        reg [7:0]   data_to_send;
        integer     timeout;
        begin
            // Configure DUT
            Len     = (data_bits == 8) ? 1'b1 : 1'b0;
            NumStop = num_stop;
            ParEn   = parity_en;
            Par     = parity_type;

            // Wait until idle
            wait_for_state(0);

            // Start bit
            send_bit_period(1'b0);

            // Wait for start detection and transition to shift state
            wait_for_state(2);

            // Send data bits LSB first
            data_to_send = data_bits;
            for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
                send_bit_period(data_to_send[0]);
                data_to_send = data_to_send >> 1;
            end

            // After data bits, if parity enabled, send parity bit
            if (parity_en) begin
                wait_for_state(3);
                // Calculate parity
                calc_parity = ^data_bits;
                case (parity_type)
                    2'b00: parity_bit = ~calc_parity; // odd parity
                    2'b01: parity_bit = calc_parity;  // even parity
                    2'b10: parity_bit = 1'b1;         // stick parity mark
                    2'b11: parity_bit = 1'b0;         // stick parity space
                    default: parity_bit = 1'b0;
                endcase
                send_bit_period(parity_bit);
            end

            // Stop bits
            wait_for_state(4);
            // Send first stop bit (always 1)
            send_bit_period(1'b1);

            if (num_stop) begin
                // Second stop bit
                send_bit_period(1'b1);
            end

            // Now check for WE_RHR pulse
            we_seen = 1'b0;
            captured_rd = 9'b0;
            timeout = 0;
            // Wait up to 200 cycles to capture WE_RHR
            while (timeout < 200 && !we_seen) begin
                @(posedge Clk);
                timeout = timeout + 1;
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
            wait_for_state(0);
        end
    endtask

    // Task to send a frame with custom bit values (for error injection)
    task automatic send_custom_frame_and_check;
        input [7:0] data_bits;
        input       parity_en;
        input [1:0] parity_type;
        input       num_stop;
        input       inject_parity_error;  // if 1, send wrong parity
        input       inject_stop_error;    // if 1, send bad first stop bit
        input       inject_stop2_error;   // if 1, send bad second stop bit (only if num_stop=1)
        input [7:0] expected_data;
        input       expected_error;
        input       expect_we;
        reg [8:0]   captured_rd;
        reg         we_seen;
        reg         calc_parity;
        reg         parity_bit;
        integer     i;
        reg [7:0]   data_to_send;
        integer     timeout;
        begin
            // Configure DUT
            Len     = (data_bits == 8) ? 1'b1 : 1'b0;
            NumStop = num_stop;
            ParEn   = parity_en;
            Par     = parity_type;

            // Wait until idle
            wait_for_state(0);

            // Start bit
            send_bit_period(1'b0);

            // Wait for start detection and transition to shift state
            wait_for_state(2);

            // Send data bits LSB first
            data_to_send = data_bits;
            for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
                send_bit_period(data_to_send[0]);
                data_to_send = data_to_send >> 1;
            end

            // After data bits, if parity enabled, send parity bit
            if (parity_en) begin
                wait_for_state(3);
                // Calculate parity
                calc_parity = ^data_bits;
                case (parity_type)
                    2'b00: parity_bit = ~calc_parity; // odd parity
                    2'b01: parity_bit = calc_parity;  // even parity
                    2'b10: parity_bit = 1'b1;         // stick parity mark
                    2'b11: parity_bit = 1'b0;         // stick parity space
                    default: parity_bit = 1'b0;
                endcase
                if (inject_parity_error) begin
                    parity_bit = ~parity_bit;
                end
                send_bit_period(parity_bit);
            end

            // Stop bits
            wait_for_state(4);
            // Send first stop bit
            if (inject_stop_error) begin
                send_bit_period(1'b0);
            end else begin
                send_bit_period(1'b1);
            end

            if (num_stop) begin
                // Second stop bit
                if (inject_stop2_error) begin
                    send_bit_period(1'b0);
                end else begin
                    send_bit_period(1'b1);
                end
            end

            // Now check for WE_RHR pulse
            we_seen = 1'b0;
            captured_rd = 9'b0;
            timeout = 0;
            // Wait up to 200 cycles to capture WE_RHR
            while (timeout < 200 && !we_seen) begin
                @(posedge Clk);
                timeout = timeout + 1;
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
            wait_for_state(0);
        end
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
        send_frame_and_check(8'hA5, 1'b0, 2'b00, 1'b0, 8'hA5, 1'b0, 1'b1);

        $display("Test: output_enabled - 7 data bits, no parity, 1 stop bit");
        send_frame_and_check(8'h55, 1'b0, 2'b00, 1'b0, 8'h55, 1'b0, 1'b1);

        // ============================================
        // Scenario: output_disabled
        // When no start bit detected, WE_RHR should not pulse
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
        send_frame_and_check(8'h00, 1'b0, 2'b00, 1'b0, 8'h00, 1'b0, 1'b1);

        // ============================================
        // Scenario: valid_output_nonzero
        // Test various data patterns
        // ============================================
        $display("Test: valid_output_nonzero - 8 data bits 0xFF");
        send_frame_and_check(8'hFF, 1'b0, 2'b00, 1'b0, 8'hFF, 1'b0, 1'b1);

        $display("Test: valid_output_nonzero - 8 data bits 0x12 with even parity");
        send_frame_and_check(8'h12, 1'b1, 2'b01, 1'b0, 8'h12, 1'b0, 1'b1);

        $display("Test: valid_output_nonzero - 8 data bits 0x12 with odd parity");
        send_frame_and_check(8'h12, 1'b1, 2'b00, 1'b0, 8'h12, 1'b0, 1'b1);

        // ============================================
        // Scenario: error_output_enabled
        // Parity error and framing error should set error bit in RD[8]
        // ============================================
        $display("Test: error_output_enabled - parity error (send wrong parity)");
        send_custom_frame_and_check(
            .data_bits(8'h12),
            .parity_en(1'b1),
            .parity_type(2'b01),  // even parity
            .num_stop(1'b0),
            .inject_parity_error(1'b1),
            .inject_stop_error(1'b0),
            .inject_stop2_error(1'b0),
            .expected_data(8'h12),
            .expected_error(1'b1),
            .expect_we(1'b1)
        );

        $display("Test: error_output_enabled - framing error (bad stop bit)");
        send_custom_frame_and_check(
            .data_bits(8'h33),
            .parity_en(1'b0),
            .parity_type(2'b00),
            .num_stop(1'b0),
            .inject_parity_error(1'b0),
            .inject_stop_error(1'b1),
            .inject_stop2_error(1'b0),
            .expected_data(8'h33),
            .expected_error(1'b1),
            .expect_we(1'b1)
        );

        // Test with 2 stop bits, second stop bit bad
        $display("Test: error_output_enabled - framing error with 2 stop bits (second bad)");
        send_custom_frame_and_check(
            .data_bits(8'h77),
            .parity_en(1'b0),
            .parity_type(2'b00),
            .num_stop(1'b1),  // 2 stop bits
            .inject_parity_error(1'b0),
            .inject_stop_error(1'b0),
            .inject_stop2_error(1'b1),
            .expected_data(8'h77),
            .expected_error(1'b1),
            .expect_we(1'b1)
        );

        // Test stick parity
        $display("Test: valid_output_nonzero - stick parity mark (Par=10)");
        send_frame_and_check(8'h55, 1'b1, 2'b10, 1'b0, 8'h55, 1'b0, 1'b1);

        $display("Test: valid_output_nonzero - stick parity space (Par=11)");
        send_frame_and_check(8'h55, 1'b1, 2'b11, 1'b0, 8'h55, 1'b0, 1'b1);

        // Test 7-bit data with parity
        $display("Test: valid_output_nonzero - 7 data bits with even parity");
        send_frame_and_check(8'h55, 1'b1, 2'b01, 1'b0, 8'h55, 1'b0, 1'b1);

        // All tests passed
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

endmodule
