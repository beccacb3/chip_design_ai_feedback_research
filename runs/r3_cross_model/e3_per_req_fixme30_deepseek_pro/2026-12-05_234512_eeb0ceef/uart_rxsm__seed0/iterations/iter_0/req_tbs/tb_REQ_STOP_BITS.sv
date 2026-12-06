module tb_REQ_STOP_BITS;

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

    // Task to apply reset
    task automatic apply_reset();
        Rst    = 1'b1;
        CE_16x = 1'b0;
        RxD    = 1'b1;  // idle line
        repeat(4) @(posedge Clk);
        Rst    = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to send a complete UART frame
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_en: 1 to include parity bit
    // parity_type: 2'b00=odd, 2'b01=even, 2'b10/2'b11=stick
    // stop_bits: 1 or 2
    // stop_value: value of stop bit(s) to send (1'b1 for valid, 1'b0 for invalid)
    task automatic send_frame(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       stop_bits,
        input       stop_value
    );
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [3:0] num_data_bits;

        // Determine number of data bits
        num_data_bits = Len ? 4'd8 : 4'd7;
        data_to_send  = data_bits;

        // Start bit
        RxD = 1'b0;
        // Wait for 16 CE_16x cycles (one bit period)
        repeat(16) begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end

        // Data bits (LSB first)
        for (i = 0; i < num_data_bits; i = i + 1) begin
            RxD = data_to_send[i];
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Parity bit (if enabled)
        if (parity_en) begin
            parity_bit = calculate_parity(data_to_send, num_data_bits, parity_type);
            RxD = parity_bit;
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Stop bit(s)
        for (i = 0; i < stop_bits; i = i + 1) begin
            RxD = stop_value;
            repeat(16) begin
                @(posedge Clk);
                CE_16x = 1'b1;
                @(posedge Clk);
                CE_16x = 1'b0;
            end
        end

        // Return to idle
        RxD = 1'b1;
        // Wait a few cycles for state machine to settle
        repeat(32) begin
            @(posedge Clk);
            CE_16x = 1'b1;
            @(posedge Clk);
            CE_16x = 1'b0;
        end
    endtask

    // Function to calculate expected parity
    function automatic calculate_parity(
        input [7:0] data,
        input [3:0] num_bits,
        input [1:0] parity_type
    );
        reg parity;
        integer j;
        begin
            parity = 1'b0;
            for (j = 0; j < num_bits; j = j + 1) begin
                parity = parity ^ data[j];
            end
            case (parity_type)
                2'b00: calculate_parity = ~parity;  // odd parity
                2'b01: calculate_parity = parity;   // even parity
                2'b10: calculate_parity = 1'b0;     // stick parity 0
                2'b11: calculate_parity = 1'b1;     // stick parity 1
                default: calculate_parity = 1'bx;
            endcase
        end
    endfunction

    // Task to wait until a specific state output is asserted
    task automatic wait_for_state(input signal, input string state_name);
        integer timeout;
        timeout = 0;
        while (signal !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Timeout waiting for state %s", state_name);
        end
    endtask

    // Task to check that a state output is asserted
    task automatic check_state_asserted(input signal, input string state_name);
        if (signal !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected %s to be asserted, but it is not", state_name);
        end
    endtask

    // Task to check that a state output is deasserted
    task automatic check_state_deasserted(input signal, input string state_name);
        if (signal !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected %s to be deasserted, but it is not", state_name);
        end
    endtask

    // Task to check that WE_RHR is asserted and RD has expected value
    task automatic check_valid_reception(
        input [7:0] expected_data,
        input       expected_error_bit
    );
        // Wait for WE_RHR to be asserted
        wait_for_state(WE_RHR, "WE_RHR");
        @(posedge Clk); // Capture the output
        if (RD[7:0] !== expected_data) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] RD data mismatch. Expected 0x%02h, got 0x%02h",
                   expected_data, RD[7:0]);
        end
        if (RD[8] !== expected_error_bit) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] RD error bit mismatch. Expected %b, got %b",
                   expected_error_bit, RD[8]);
        end
        // Wait for WE_RHR to deassert
        repeat(10) @(posedge Clk);
    endtask

    // Task to check that RxError is asserted
    task automatic check_error_asserted();
        wait_for_state(RxError, "RxError");
        check_state_asserted(RxError, "RxError");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b1;  // 8 data bits
        NumStop = 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;

        // Apply reset
        apply_reset();

        // Verify initial state is idle/wait
        check_state_asserted(RxIdle, "RxIdle after reset");
        check_state_asserted(RxWait, "RxWait after reset");

        // =============================================
        // Test 1: one_stop_mode with valid stop bit
        // =============================================
        $display("Test 1: one_stop_mode with valid stop bit");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'hA5, 1'b0, 2'b00, 1, 1'b1);  // valid stop bit = 1
        // Check that we go through stop state
        wait_for_state(RxStop, "RxStop");
        check_state_asserted(RxStop, "RxStop in one_stop_mode");
        // Check valid reception
        check_valid_reception(8'hA5, 1'b0);
        // Verify no error
        check_state_deasserted(RxError, "RxError after valid stop");
        $display("Test 1 PASSED");

        // =============================================
        // Test 2: two_stop_mode with valid stop bits
        // =============================================
        $display("Test 2: two_stop_mode with valid stop bits");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h3C, 1'b0, 2'b00, 2, 1'b1);  // both stop bits valid
        // Check that we go through stop state
        wait_for_state(RxStop, "RxStop");
        check_state_asserted(RxStop, "RxStop in two_stop_mode");
        // Check valid reception
        check_valid_reception(8'h3C, 1'b0);
        // Verify no error
        check_state_deasserted(RxError, "RxError after valid two stop bits");
        $display("Test 2 PASSED");

        // =============================================
        // Test 3: first_stop_state in two_stop_mode
        // =============================================
        $display("Test 3: first_stop_state in two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // We need to observe the state machine during the first stop bit.
        // The RxStop signal should be asserted during both stop bits.
        // We'll send a frame and monitor RxStop during the stop bit period.
        fork
            begin
                // Monitor RxStop during the stop bit period
                // After data bits, we expect RxStop to be asserted
                wait(RxStop === 1'b1);
                $display("RxStop asserted during first stop bit");
                // Wait for it to deassert (after second stop bit)
                wait(RxStop === 1'b0);
                $display("RxStop deasserted after stop bits");
            end
            begin
                send_frame(8'h55, 1'b0, 2'b00, 2, 1'b1);
            end
        join
        // Check valid reception
        check_valid_reception(8'h55, 1'b0);
        $display("Test 3 PASSED");

        // =============================================
        // Test 4: second_stop_state in two_stop_mode
        // =============================================
        $display("Test 4: second_stop_state in two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Send a frame and verify that RxStop remains asserted through both stop bits
        fork
            begin
                reg stop_asserted_first;
                stop_asserted_first = 1'b0;
                wait(RxStop === 1'b1);
                stop_asserted_first = 1'b1;
                // Wait for some time and check it's still asserted (second stop bit)
                repeat(20) @(posedge Clk);
                if (RxStop !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop deasserted prematurely during second stop bit");
                end
                $display("RxStop remains asserted during second stop bit");
            end
            begin
                send_frame(8'hAA, 1'b0, 2'b00, 2, 1'b1);
            end
        join
        // Check valid reception
        check_valid_reception(8'hAA, 1'b0);
        $display("Test 4 PASSED");

        // =============================================
        // Test 5: valid_stop in one_stop_mode
        // =============================================
        $display("Test 5: valid_stop in one_stop_mode");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'hFF, 1'b0, 2'b00, 1, 1'b1);  // valid stop bit
        check_valid_reception(8'hFF, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop in one_stop_mode");
        $display("Test 5 PASSED");

        // =============================================
        // Test 6: valid_stop in two_stop_mode
        // =============================================
        $display("Test 6: valid_stop in two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h00, 1'b0, 2'b00, 2, 1'b1);  // both stop bits valid
        check_valid_reception(8'h00, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop in two_stop_mode");
        $display("Test 6 PASSED");

        // =============================================
        // Test 7: invalid_stop in one_stop_mode
        // =============================================
        $display("Test 7: invalid_stop in one_stop_mode");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h12, 1'b0, 2'b00, 1, 1'b0);  // invalid stop bit = 0
        // Should detect error
        check_error_asserted();
        // Check that RD has error bit set
        wait_for_state(WE_RHR, "WE_RHR after invalid stop");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid stop in one_stop_mode");
        end
        $display("Test 7 PASSED");

        // =============================================
        // Test 8: invalid_stop in two_stop_mode (first stop bit invalid)
        // =============================================
        $display("Test 8: invalid_stop in two_stop_mode (first stop bit invalid)");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Send frame with first stop bit invalid, second valid
        // We need to manually control the bits to send invalid first stop
        begin
            integer i;
            reg [7:0] data_to_send;
            data_to_send = 8'h34;
            // Start bit
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Data bits
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) begin
                    @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
                end
            end
            // First stop bit invalid
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Second stop bit valid
            RxD = 1'b1;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Return to idle
            RxD = 1'b1;
            repeat(32) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
        end
        // Should detect error on first stop bit
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after invalid first stop");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid first stop in two_stop_mode");
        end
        $display("Test 8 PASSED");

        // =============================================
        // Test 9: invalid_stop in two_stop_mode (second stop bit invalid)
        // =============================================
        $display("Test 9: invalid_stop in two_stop_mode (second stop bit invalid)");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Send frame with first stop bit valid, second invalid
        begin
            integer i;
            reg [7:0] data_to_send;
            data_to_send = 8'h56;
            // Start bit
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Data bits
            for (i = 0; i < 8; i = i + 1) begin
                RxD = data_to_send[i];
                repeat(16) begin
                    @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
                end
            end
            // First stop bit valid
            RxD = 1'b1;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Second stop bit invalid
            RxD = 1'b0;
            repeat(16) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
            // Return to idle
            RxD = 1'b1;
            repeat(32) begin
                @(posedge Clk); CE_16x = 1'b1; @(posedge Clk); CE_16x = 1'b0;
            end
        end
        // Should detect error on second stop bit
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after invalid second stop");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid second stop in two_stop_mode");
        end
        $display("Test 9 PASSED");

        // =============================================
        // Test 10: invalid_stop in two_stop_mode (both stop bits invalid)
        // =============================================
        $display("Test 10: invalid_stop in two_stop_mode (both stop bits invalid)");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h78, 1'b0, 2'b00, 2, 1'b0);  // both stop bits invalid
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after both stops invalid");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after both stops invalid in two_stop_mode");
        end
        $display("Test 10 PASSED");

        // =============================================
        // Test 11: one_stop_mode with 7 data bits and valid stop
        // =============================================
        $display("Test 11: one_stop_mode with 7 data bits and valid stop");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b0;  // 7 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h55, 1'b0, 2'b00, 1, 1'b1);  // valid stop bit
        check_valid_reception(8'h55, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop with 7 data bits");
        $display("Test 11 PASSED");

        // =============================================
        // Test 12: two_stop_mode with 7 data bits and valid stops
        // =============================================
        $display("Test 12: two_stop_mode with 7 data bits and valid stops");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b0;  // 7 data bits
        ParEn   = 1'b0;  // no parity
        send_frame(8'h7F, 1'b0, 2'b00, 2, 1'b1);  // both stop bits valid
        check_valid_reception(8'h7F, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stops with 7 data bits");
        $display("Test 12 PASSED");

        // =============================================
        // Test 13: one_stop_mode with parity and valid stop
        // =============================================
        $display("Test 13: one_stop_mode with parity and valid stop");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b1;  // parity enabled
        Par     = 2'b01; // even parity
        send_frame(8'h33, 1'b1, 2'b01, 1, 1'b1);  // valid stop bit
        check_valid_reception(8'h33, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stop with parity");
        $display("Test 13 PASSED");

        // =============================================
        // Test 14: two_stop_mode with parity and valid stops
        // =============================================
        $display("Test 14: two_stop_mode with parity and valid stops");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b1;  // parity enabled
        Par     = 2'b00; // odd parity
        send_frame(8'h44, 1'b1, 2'b00, 2, 1'b1);  // both stop bits valid
        check_valid_reception(8'h44, 1'b0);
        check_state_deasserted(RxError, "RxError after valid stops with parity");
        $display("Test 14 PASSED");

        // =============================================
        // Test 15: invalid_stop with parity enabled
        // =============================================
        $display("Test 15: invalid_stop with parity enabled");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b1;  // parity enabled
        Par     = 2'b00; // odd parity
        send_frame(8'h66, 1'b1, 2'b00, 1, 1'b0);  // invalid stop bit
        check_error_asserted();
        wait_for_state(WE_RHR, "WE_RHR after invalid stop with parity");
        @(posedge Clk);
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Expected error bit set after invalid stop with parity");
        end
        $display("Test 15 PASSED");

        // =============================================
        // Test 16: Verify RxStop is not asserted outside of stop phase
        // =============================================
        $display("Test 16: Verify RxStop is not asserted outside of stop phase");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        // Before sending frame, RxStop should be deasserted
        check_state_deasserted(RxStop, "RxStop before frame");
        // Send a valid frame
        send_frame(8'h11, 1'b0, 2'b00, 1, 1'b1);
        // After frame, RxStop should be deasserted
        check_state_deasserted(RxStop, "RxStop after frame");
        $display("Test 16 PASSED");

        // =============================================
        // Test 17: Verify state transitions through stop for one_stop_mode
        // =============================================
        $display("Test 17: Verify state transitions through stop for one_stop_mode");
        NumStop = 1'b0;  // 1 stop bit
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        fork
            begin
                // Monitor state sequence
                wait(RxShift === 1'b1);
                $display("RxShift asserted");
                wait(RxStop === 1'b1);
                $display("RxStop asserted after shift");
                wait(RxStop === 1'b0);
                $display("RxStop deasserted");
            end
            begin
                send_frame(8'h22, 1'b0, 2'b00, 1, 1'b1);
            end
        join
        check_valid_reception(8'h22, 1'b0);
        $display("Test 17 PASSED");

        // =============================================
        // Test 18: Verify state transitions through stop for two_stop_mode
        // =============================================
        $display("Test 18: Verify state transitions through stop for two_stop_mode");
        NumStop = 1'b1;  // 2 stop bits
        Len     = 1'b1;  // 8 data bits
        ParEn   = 1'b0;  // no parity
        fork
            begin
                reg stop_asserted_time;
                stop_asserted_time = 0;
                wait(RxShift === 1'b1);
                $display("RxShift asserted");
                wait(RxStop === 1'b1);
                $display("RxStop asserted after shift");
                // Count how long RxStop stays asserted (should be ~32 CE_16x cycles)
                repeat(30) @(posedge Clk);
                if (RxStop !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop deasserted too early in two_stop_mode");
                end
                $display("RxStop still asserted during second stop bit");
                wait(RxStop === 1'b0);
                $display("RxStop deasserted after both stop bits");
            end
            begin
                send_frame(8'h44, 1'b0, 2'b00, 2, 1'b1);
            end
        join
        check_valid_reception(8'h44, 1'b0);
        $display("Test 18 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end

endmodule
