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

    // Task to pulse CE_16x for one clock cycle
    task automatic pulse_ce;
        begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end
    endtask

    // Task to send a complete UART frame and verify RD/WE_RHR
    // Arguments passed as individual regs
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
        reg [7:0]   shift_data;
        begin
            // Configure DUT
            Len     = (data_bits == 8) ? 1'b1 : 1'b0;
            NumStop = num_stop;
            ParEn   = parity_en;
            Par     = parity_type;

            // Wait until idle
            wait_for_state(0);

            // Start bit
            RxD = 1'b0;
            // Wait for start detection
            wait_for_state(1);
            // Pulse CE_16x to advance through start state
            pulse_ce();
            pulse_ce();
            wait_for_state(2);

            // Send data bits LSB first
            data_to_send = data_bits;
            for (i = 0; i < (Len ? 8 : 7); i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                pulse_ce();
                repeat(1) @(posedge Clk);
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
                RxD = parity_bit;
                pulse_ce();
                repeat(1) @(posedge Clk);
            end

            // Stop bits
            wait_for_state(4);
            // Send first stop bit (always 1)
            RxD = 1'b1;
            pulse_ce();
            repeat(1) @(posedge Clk);

            if (num_stop) begin
                // Second stop bit
                RxD = 1'b1;
                pulse_ce();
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

            wait_for_state(0);

            // Start bit
            RxD = 1'b0;
            wait_for_state(1);
            pulse_ce();
            pulse_ce();
            wait_for_state(2);

            // Send data bits
            data_to_send = data_bits;
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                pulse_ce();
                repeat(1) @(posedge Clk);
            end

            // Parity state - send wrong parity
            wait_for_state(3);
            calc_parity = ^data_bits;
            // Correct even parity would be calc_parity, send opposite
            wrong_parity_bit = ~calc_parity;
            RxD = wrong_parity_bit;
            pulse_ce();
            repeat(1) @(posedge Clk);

            // Stop bit
            wait_for_state(4);
            RxD = 1'b1;
            pulse_ce();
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
            wait_for_state(0);
        end

        $display("Test: error_output_enabled - framing error (bad stop bit)");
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

            wait_for_state(0);

            // Start bit
            RxD = 1'b0;
            wait_for_state(1);
            pulse_ce();
            pulse_ce();
            wait_for_state(2);

            // Send data bits
            data_to_send = data_bits;
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                pulse_ce();
                repeat(1) @(posedge Clk);
            end

            // Stop bit - send 0 instead of 1
            wait_for_state(4);
            RxD = 1'b0; // bad stop bit
            pulse_ce();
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
            wait_for_state(0);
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

            wait_for_state(0);

            // Start bit
            RxD = 1'b0;
            wait_for_state(1);
            pulse_ce();
            pulse_ce();
            wait_for_state(2);

            // Send data bits
            data_to_send = data_bits;
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[0];
                data_to_send = data_to_send >> 1;
                pulse_ce();
                repeat(1) @(posedge Clk);
            end

            // First stop bit good
            wait_for_state(4);
            RxD = 1'b1;
            pulse_ce();
            repeat(1) @(posedge Clk);

            // Second stop bit bad
            RxD = 1'b0;
            pulse_ce();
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
            wait_for_state(0);
        end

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
