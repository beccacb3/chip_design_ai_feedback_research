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
    // Single-cycle pulse every 16 clock cycles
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

    // Task to wait for N CE_16x pulses
    task automatic wait_ce_pulses;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge Clk);
                while (CE_16x !== 1'b1) begin
                    @(posedge Clk);
                end
            end
        end
    endtask

    // Task to apply reset
    task automatic apply_reset;
        begin
            Rst <= 1'b1;
            RxD <= 1'b1; // idle line
            repeat(5) @(posedge Clk);
            Rst <= 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to send a complete UART frame
    // data_bits: 7 or 8 bits of data
    // parity_en: 0 or 1
    // parity_type: 2'b00=odd, 2'b01=even, 2'b10/2'b11=stick
    // stop_bits: 1 or 2
    // stop_value: value of stop bit(s) to send (1'b0 or 1'b1)
    task automatic send_frame;
        input [7:0] data_bits;
        input       parity_en;
        input [1:0] parity_type;
        input       stop_bits;
        input       stop_value;
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [3:0] num_data_bits;
        begin
            // Determine number of data bits
            num_data_bits = Len ? 4'd8 : 4'd7;
            data_to_send = data_bits;

            // Start bit
            RxD <= 1'b0;
            wait_ce_pulses(1);

            // Data bits (LSB first)
            for (i = 0; i < num_data_bits; i++) begin
                RxD <= data_to_send[i];
                wait_ce_pulses(1);
            end

            // Parity bit if enabled
            if (parity_en) begin
                // Calculate parity over the configured number of data bits
                // Use constant part-select indices for Icarus Verilog compatibility
                if (num_data_bits == 4'd7)
                    parity_bit = ^data_to_send[6:0];
                else
                    parity_bit = ^data_to_send[7:0];

                case (parity_type)
                    2'b00: parity_bit = ~parity_bit; // odd parity
                    2'b01: parity_bit = parity_bit;  // even parity
                    2'b10: parity_bit = 1'b0;        // stick 0
                    2'b11: parity_bit = 1'b1;        // stick 1
                endcase
                RxD <= parity_bit;
                wait_ce_pulses(1);
            end

            // Stop bit(s)
            for (i = 0; i < stop_bits; i++) begin
                RxD <= stop_value;
                wait_ce_pulses(1);
            end

            // Return to idle
            RxD <= 1'b1;
        end
    endtask

    // Task to check state outputs
    task automatic check_state;
        input string state_name;
        input logic expected_rxwait;
        input logic expected_rxidle;
        input logic expected_rxstart;
        input logic expected_rxshift;
        input logic expected_rxparity;
        input logic expected_rxstop;
        input logic expected_rxerror;
        begin
            @(posedge Clk);
            #1; // small delay to allow outputs to settle
            if (RxWait  !== expected_rxwait)  $fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxWait expected %b, got %b", state_name, expected_rxwait, RxWait);
            if (RxIdle  !== expected_rxidle)  $fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxIdle expected %b, got %b", state_name, expected_rxidle, RxIdle);
            if (RxStart !== expected_rxstart) $fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxStart expected %b, got %b", state_name, expected_rxstart, RxStart);
            if (RxShift !== expected_rxshift) $fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxShift expected %b, got %b", state_name, expected_rxshift, RxShift);
            if (RxParity!== expected_rxparity)$fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxParity expected %b, got %b", state_name, expected_rxparity, RxParity);
            if (RxStop  !== expected_rxstop)  $fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxStop expected %b, got %b", state_name, expected_rxstop, RxStop);
            if (RxError !== expected_rxerror) $fatal(1, "FAIL: [REQ_STOP_BITS] %s: RxError expected %b, got %b", state_name, expected_rxerror, RxError);
        end
    endtask

    // Task to wait until a specific state signal is asserted
    task automatic wait_state_signal;
        input logic signal;
        input string signal_name;
        integer timeout;
        begin
            timeout = 0;
            while (signal !== 1'b1 && timeout < 10000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 10000) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Timeout waiting for %s to assert", signal_name);
            end
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // Test: one_stop_mode - verify NumStop=0 uses one stop bit
    task automatic test_one_stop_mode;
        begin
            $display("TEST: one_stop_mode");
            apply_reset();

            // Configure: 8 data bits, no parity, 1 stop bit
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Verify idle state
            check_state("idle_after_reset", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

            // Send a valid frame with 1 stop bit (stop_value=1)
            send_frame(8'hA5, 1'b0, 2'b00, 1, 1'b1);

            // Wait for RxStop state
            wait_state_signal(RxStop, "RxStop");

            // Verify we are in stop state
            check_state("one_stop_mode_stop", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

            // Wait for completion (WE_RHR should assert)
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify received data
            if (RD[7:0] !== 8'hA5) $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: Expected data 0xA5, got 0x%02X", RD[7:0]);
            if (RD[8] !== 1'b0)    $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: Expected no error bit, got %b", RD[8]);

            // Should return to idle/wait
            check_state("one_stop_mode_done", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

            $display("PASS: one_stop_mode");
        end
    endtask

    // Test: two_stop_mode - verify NumStop=1 uses two stop bits
    task automatic test_two_stop_mode;
        begin
            $display("TEST: two_stop_mode");
            apply_reset();

            // Configure: 8 data bits, no parity, 2 stop bits
            Len     <= 1'b1;
            NumStop <= 1'b1;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Verify idle state
            check_state("idle_after_reset", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

            // Send a valid frame with 2 stop bits (stop_value=1)
            send_frame(8'h3C, 1'b0, 2'b00, 2, 1'b1);

            // Wait for RxStop state
            wait_state_signal(RxStop, "RxStop");

            // Verify we are in stop state
            check_state("two_stop_mode_stop", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

            // Wait for completion (WE_RHR should assert)
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify received data
            if (RD[7:0] !== 8'h3C) $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: Expected data 0x3C, got 0x%02X", RD[7:0]);
            if (RD[8] !== 1'b0)    $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: Expected no error bit, got %b", RD[8]);

            // Should return to idle/wait
            check_state("two_stop_mode_done", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

            $display("PASS: two_stop_mode");
        end
    endtask

    // Test: first_stop_state - verify first stop bit state behavior
    task automatic test_first_stop_state;
        begin
            $display("TEST: first_stop_state");
            apply_reset();

            // Configure: 8 data bits, no parity, 2 stop bits
            Len     <= 1'b1;
            NumStop <= 1'b1;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with 2 stop bits
            send_frame(8'h55, 1'b0, 2'b00, 2, 1'b1);

            // Wait for RxStop state
            wait_state_signal(RxStop, "RxStop");

            // We should be in the first stop bit state
            // RxStop should be asserted
            check_state("first_stop_state", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            if (RD[7:0] !== 8'h55) $fatal(1, "FAIL: [REQ_STOP_BITS] first_stop_state: Expected data 0x55, got 0x%02X", RD[7:0]);
            if (RD[8] !== 1'b0)    $fatal(1, "FAIL: [REQ_STOP_BITS] first_stop_state: Expected no error bit, got %b", RD[8]);

            $display("PASS: first_stop_state");
        end
    endtask

    // Test: second_stop_state - verify second stop bit state behavior
    task automatic test_second_stop_state;
        begin
            $display("TEST: second_stop_state");
            apply_reset();

            // Configure: 8 data bits, no parity, 2 stop bits
            Len     <= 1'b1;
            NumStop <= 1'b1;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with 2 stop bits
            send_frame(8'hAA, 1'b0, 2'b00, 2, 1'b1);

            // Wait for RxStop state
            wait_state_signal(RxStop, "RxStop");

            // First stop bit: RxStop asserted
            check_state("second_stop_state_first", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

            // Wait one more CE_16x pulse to move to second stop bit
            wait_ce_pulses(1);

            // Should still be in RxStop state (second stop bit)
            check_state("second_stop_state_second", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            if (RD[7:0] !== 8'hAA) $fatal(1, "FAIL: [REQ_STOP_BITS] second_stop_state: Expected data 0xAA, got 0x%02X", RD[7:0]);
            if (RD[8] !== 1'b0)    $fatal(1, "FAIL: [REQ_STOP_BITS] second_stop_state: Expected no error bit, got %b", RD[8]);

            $display("PASS: second_stop_state");
        end
    endtask

    // Test: valid_stop - verify valid stop bit (logic 1) is accepted
    task automatic test_valid_stop;
        begin
            $display("TEST: valid_stop");
            apply_reset();

            // Configure: 8 data bits, no parity, 1 stop bit
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with valid stop bit (1)
            send_frame(8'h12, 1'b0, 2'b00, 1, 1'b1);

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify no error
            if (RD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: Expected no error, got error bit %b", RD[8]);
            if (RD[7:0] !== 8'h12) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: Expected data 0x12, got 0x%02X", RD[7:0]);

            // Verify RxError is not asserted
            if (RxError !== 1'b0) $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: RxError should be 0, got %b", RxError);

            $display("PASS: valid_stop");
        end
    endtask

    // Test: invalid_stop - verify invalid stop bit (logic 0) causes error
    task automatic test_invalid_stop;
        begin
            $display("TEST: invalid_stop");
            apply_reset();

            // Configure: 8 data bits, no parity, 1 stop bit
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with invalid stop bit (0)
            send_frame(8'h34, 1'b0, 2'b00, 1, 1'b0);

            // Wait for RxError state
            wait_state_signal(RxError, "RxError");

            // Verify error state
            check_state("invalid_stop_error", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

            // Wait for completion (WE_RHR should still assert with error)
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify error bit is set
            if (RD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop: Expected error bit set, got %b", RD[8]);

            // Should return to idle/wait
            check_state("invalid_stop_done", 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

            $display("PASS: invalid_stop");
        end
    endtask

    // Test: invalid_stop_two_stop_mode - verify invalid first stop bit in 2-stop mode
    task automatic test_invalid_stop_two_stop_mode;
        begin
            $display("TEST: invalid_stop_two_stop_mode");
            apply_reset();

            // Configure: 8 data bits, no parity, 2 stop bits
            Len     <= 1'b1;
            NumStop <= 1'b1;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with invalid first stop bit (0), second stop bit (1)
            // Manually construct this frame
            RxD <= 1'b0; // start bit
            wait_ce_pulses(1);
            // 8 data bits: 0x55 = 01010101
            RxD <= 1'b1; wait_ce_pulses(1); // bit 0
            RxD <= 1'b0; wait_ce_pulses(1); // bit 1
            RxD <= 1'b1; wait_ce_pulses(1); // bit 2
            RxD <= 1'b0; wait_ce_pulses(1); // bit 3
            RxD <= 1'b1; wait_ce_pulses(1); // bit 4
            RxD <= 1'b0; wait_ce_pulses(1); // bit 5
            RxD <= 1'b1; wait_ce_pulses(1); // bit 6
            RxD <= 1'b0; wait_ce_pulses(1); // bit 7
            // Invalid first stop bit
            RxD <= 1'b0; wait_ce_pulses(1);
            // Second stop bit (valid)
            RxD <= 1'b1; wait_ce_pulses(1);
            // Return to idle
            RxD <= 1'b1;

            // Wait for RxError state
            wait_state_signal(RxError, "RxError");

            // Verify error state
            check_state("invalid_stop_two_stop_error", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify error bit is set
            if (RD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop_two_stop_mode: Expected error bit set, got %b", RD[8]);

            $display("PASS: invalid_stop_two_stop_mode");
        end
    endtask

    // Test: invalid_second_stop - verify invalid second stop bit in 2-stop mode
    task automatic test_invalid_second_stop;
        begin
            $display("TEST: invalid_second_stop");
            apply_reset();

            // Configure: 8 data bits, no parity, 2 stop bits
            Len     <= 1'b1;
            NumStop <= 1'b1;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with valid first stop bit (1), invalid second stop bit (0)
            RxD <= 1'b0; // start bit
            wait_ce_pulses(1);
            // 8 data bits: 0xAA = 10101010
            RxD <= 1'b0; wait_ce_pulses(1); // bit 0
            RxD <= 1'b1; wait_ce_pulses(1); // bit 1
            RxD <= 1'b0; wait_ce_pulses(1); // bit 2
            RxD <= 1'b1; wait_ce_pulses(1); // bit 3
            RxD <= 1'b0; wait_ce_pulses(1); // bit 4
            RxD <= 1'b1; wait_ce_pulses(1); // bit 5
            RxD <= 1'b0; wait_ce_pulses(1); // bit 6
            RxD <= 1'b1; wait_ce_pulses(1); // bit 7
            // Valid first stop bit
            RxD <= 1'b1; wait_ce_pulses(1);
            // Invalid second stop bit
            RxD <= 1'b0; wait_ce_pulses(1);
            // Return to idle
            RxD <= 1'b1;

            // Wait for RxError state
            wait_state_signal(RxError, "RxError");

            // Verify error state
            check_state("invalid_second_stop_error", 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify error bit is set
            if (RD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_second_stop: Expected error bit set, got %b", RD[8]);

            $display("PASS: invalid_second_stop");
        end
    endtask

    // Test: stop_with_parity - verify stop bit behavior with parity enabled
    task automatic test_stop_with_parity;
        begin
            $display("TEST: stop_with_parity");
            apply_reset();

            // Configure: 8 data bits, even parity, 1 stop bit
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b1;
            Par     <= 2'b01; // even parity

            // Send a frame with valid stop bit
            send_frame(8'h0F, 1'b1, 2'b01, 1, 1'b1);

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify no error
            if (RD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_STOP_BITS] stop_with_parity: Expected no error, got error bit %b", RD[8]);
            if (RD[7:0] !== 8'h0F) $fatal(1, "FAIL: [REQ_STOP_BITS] stop_with_parity: Expected data 0x0F, got 0x%02X", RD[7:0]);

            $display("PASS: stop_with_parity");
        end
    endtask

    // Test: stop_with_7bit_data - verify stop bit behavior with 7-bit data
    task automatic test_stop_with_7bit_data;
        begin
            $display("TEST: stop_with_7bit_data");
            apply_reset();

            // Configure: 7 data bits, no parity, 1 stop bit
            Len     <= 1'b0;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with 7 data bits and valid stop bit
            // 7-bit data: 0x55 = 1010101 (LSB first)
            RxD <= 1'b0; // start bit
            wait_ce_pulses(1);
            RxD <= 1'b1; wait_ce_pulses(1); // bit 0
            RxD <= 1'b0; wait_ce_pulses(1); // bit 1
            RxD <= 1'b1; wait_ce_pulses(1); // bit 2
            RxD <= 1'b0; wait_ce_pulses(1); // bit 3
            RxD <= 1'b1; wait_ce_pulses(1); // bit 4
            RxD <= 1'b0; wait_ce_pulses(1); // bit 5
            RxD <= 1'b1; wait_ce_pulses(1); // bit 6
            // Valid stop bit
            RxD <= 1'b1; wait_ce_pulses(1);
            RxD <= 1'b1;

            // Wait for completion
            wait_state_signal(WE_RHR, "WE_RHR");

            // Verify no error
            if (RD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_STOP_BITS] stop_with_7bit_data: Expected no error, got error bit %b", RD[8]);
            // For 7-bit data, check the lower 7 bits
            if (RD[6:0] !== 7'h55) $fatal(1, "FAIL: [REQ_STOP_BITS] stop_with_7bit_data: Expected data 0x55, got 0x%02X", RD[7:0]);

            $display("PASS: stop_with_7bit_data");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Rst     = 1'b1;
        CE_16x  = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;

        // Release reset
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        // Run all tests
        test_one_stop_mode();
        test_two_stop_mode();
        test_first_stop_state();
        test_second_stop_state();
        test_valid_stop();
        test_invalid_stop();
        test_invalid_stop_two_stop_mode();
        test_invalid_second_stop();
        test_stop_with_parity();
        test_stop_with_7bit_data();

        // All tests passed
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end

endmodule
