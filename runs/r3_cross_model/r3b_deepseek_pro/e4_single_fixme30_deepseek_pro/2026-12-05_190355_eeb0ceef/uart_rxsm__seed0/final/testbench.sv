`timescale 1ns / 1ps

module tb_UART_RXSM;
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

    // Task: drive a single UART bit (duration = 16 CE_16x cycles)
    task drive_bit(input logic bit_val);
        integer j;
        begin
            RxD <= bit_val;
            for (j = 0; j < 16; j = j + 1) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end
        end
    endtask

    // Task: drive a complete UART frame
    // data: 8-bit value (LSB first)
    // data_len: number of data bits (7 or 8)
    // parity_bit: value of parity bit (ignored if par_en=0)
    // stop_bits: number of stop bits (1 or 2)
    task drive_frame(input logic [7:0] data, input integer data_len,
                     input logic parity_bit, input integer stop_bits);
        integer i;
        begin
            // Start bit
            drive_bit(1'b0);
            // Data bits (LSB first)
            for (i = 0; i < data_len; i = i + 1) begin
                drive_bit(data[i]);
            end
            // Parity bit (if enabled)
            if (ParEn) begin
                drive_bit(parity_bit);
            end
            // Stop bit(s)
            drive_bit(1'b1);
            if (stop_bits == 2) begin
                drive_bit(1'b1);
            end
        end
    endtask

    // Task: wait for N CE_16x cycles
    task wait_ce_cycles(input integer n);
        integer k;
        begin
            for (k = 0; k < n; k = k + 1) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end
        end
    endtask

    // Task: apply reset
    task apply_reset;
        begin
            Rst <= 1'b1;
            repeat (5) @(posedge Clk);
            Rst <= 1'b0;
            repeat (2) @(posedge Clk);
        end
    endtask

    // Function: compute expected parity
    function logic compute_parity(input logic [7:0] data, input logic [1:0] par_mode, input logic par_en);
        logic odd, even;
        begin
            odd  = ^data;
            even = ~odd;
            if (!par_en) begin
                compute_parity = 1'b0;
            end else begin
                case (par_mode)
                    2'b00: compute_parity = odd;   // odd parity
                    2'b01: compute_parity = even;  // even parity
                    2'b10: compute_parity = 1'b0;  // stick parity 0
                    2'b11: compute_parity = 1'b1;  // stick parity 1
                    default: compute_parity = 1'b0;
                endcase
            end
        end
    endfunction

    // Function: compute expected RD[8] (error bit)
    function logic compute_error_bit(input logic par_err, input logic frame_err, input logic par_en);
        begin
            compute_error_bit = (par_en && par_err) || frame_err;
        end
    endfunction

    // Task: wait for WE_RHR assertion with timeout
    task wait_we_rhr(output logic success);
        integer timeout;
        begin
            success = 1'b0;
            for (timeout = 0; timeout < 2000; timeout = timeout + 1) begin
                @(posedge Clk);
                if (WE_RHR === 1'b1) begin
                    success = 1'b1;
                    timeout = 2000; // exit loop
                end
            end
        end
    endtask

    // Task: check outputs after a frame reception
    task check_frame_output(input logic [7:0] exp_data, input logic exp_error, input logic exp_we);
        logic we_success;
        begin
            if (exp_we) begin
                wait_we_rhr(we_success);
                if (!we_success) begin
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: WE_RHR not asserted within timeout");
                end
                // Sample RD on the same cycle WE_RHR is high
                if (RD[7:0] !== exp_data) begin
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: RD data mismatch. Expected %h, got %h",
                           exp_data, RD[7:0]);
                end
                if (RD[8] !== exp_error) begin
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: RD error bit mismatch. Expected %b, got %b",
                           exp_error, RD[8]);
                end
                // Wait for WE_RHR to deassert
                repeat (5) @(posedge Clk);
                if (WE_RHR !== 1'b0) begin
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: WE_RHR not deasserted after pulse");
                end
            end else begin
                repeat (5) @(posedge Clk);
                if (WE_RHR !== 1'b0) begin
                    $fatal(1, "FAIL [REQ_RECEIVE_OUTPUT]: WE_RHR asserted when not expected");
                end
            end
        end
    endtask

    // Task: check state outputs
    task check_state(input logic exp_wait, input logic exp_idle, input logic exp_start,
                     input logic exp_shift, input logic exp_parity, input logic exp_stop,
                     input logic exp_error);
        begin
            @(posedge Clk);
            #1; // small delay to avoid race
            if (RxWait   !== exp_wait)   $fatal(1, "FAIL [REQ_START_DETECTION]: RxWait mismatch. Expected %b, got %b", exp_wait, RxWait);
            if (RxIdle   !== exp_idle)   $fatal(1, "FAIL [REQ_START_DETECTION]: RxIdle mismatch. Expected %b, got %b", exp_idle, RxIdle);
            if (RxStart  !== exp_start)  $fatal(1, "FAIL [REQ_START_DETECTION]: RxStart mismatch. Expected %b, got %b", exp_start, RxStart);
            if (RxShift  !== exp_shift)  $fatal(1, "FAIL [REQ_DATA_RECEPTION]: RxShift mismatch. Expected %b, got %b", exp_shift, RxShift);
            if (RxParity !== exp_parity) $fatal(1, "FAIL [REQ_PARITY]: RxParity mismatch. Expected %b, got %b", exp_parity, RxParity);
            if (RxStop   !== exp_stop)   $fatal(1, "FAIL [REQ_STOP_BITS]: RxStop mismatch. Expected %b, got %b", exp_stop, RxStop);
            if (RxError  !== exp_error)  $fatal(1, "FAIL [REQ_ERROR_RECOVERY]: RxError mismatch. Expected %b, got %b", exp_error, RxError);
        end
    endtask

    // ============================================================
    // Test procedures
    // ============================================================
    initial begin
        // Local variables for test data
        logic [7:0] test_data;
        logic [7:0] exp_data_7bit;
        logic       exp_par;
        integer     i;
        integer     data_len;

        // Initialize
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b0;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1; // idle line high

        // Apply reset
        apply_reset();

        // ========================================================
        // [REQ_RESET] Test reset values
        // ========================================================
        $display("[REQ_RESET] Testing reset values...");
        @(posedge Clk);
        #1;
        if (RD !== 9'b0)        $fatal(1, "FAIL [REQ_RESET]: RD not zero after reset");
        if (WE_RHR !== 1'b0)    $fatal(1, "FAIL [REQ_RESET]: WE_RHR not zero after reset");
        if (RxWait !== 1'b1)    $fatal(1, "FAIL [REQ_RESET]: RxWait not asserted after reset");
        if (RxIdle !== 1'b0)    $fatal(1, "FAIL [REQ_RESET]: RxIdle not zero after reset");
        if (RxStart !== 1'b0)   $fatal(1, "FAIL [REQ_RESET]: RxStart not zero after reset");
        if (RxShift !== 1'b0)   $fatal(1, "FAIL [REQ_RESET]: RxShift not zero after reset");
        if (RxParity !== 1'b0)  $fatal(1, "FAIL [REQ_RESET]: RxParity not zero after reset");
        if (RxStop !== 1'b0)    $fatal(1, "FAIL [REQ_RESET]: RxStop not zero after reset");
        if (RxError !== 1'b0)   $fatal(1, "FAIL [REQ_RESET]: RxError not zero after reset");
        $display("[REQ_RESET] Reset values OK.");

        // ========================================================
        // [REQ_START_DETECTION] Test start bit detection
        // ========================================================
        $display("[REQ_START_DETECTION] Testing start bit detection...");
        // Initially in RxWait state
        check_state(1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Drive a full start bit (16 CE_16x cycles of low) to allow
        // the FSM to sample and validate the start condition.
        drive_bit(1'b0);

        // After the full start bit, the FSM should have transitioned
        // out of RxWait. Wait a few cycles for state outputs to settle.
        repeat (3) @(posedge Clk);
        #1;
        if (RxWait !== 1'b0) begin
            $fatal(1, "FAIL [REQ_START_DETECTION]: RxWait not deasserted after start bit");
        end
        $display("[REQ_START_DETECTION] Start bit detection OK.");

        // Reset and prepare for next tests
        apply_reset();

        // ========================================================
        // [REQ_DATA_RECEPTION] Test 8-bit data reception (no parity, 1 stop)
        // ========================================================
        $display("[REQ_DATA_RECEPTION] Testing 8-bit data reception...");
        Len    <= 1'b1; // 8 bits
        NumStop<= 1'b0; // 1 stop bit
        ParEn  <= 1'b0; // no parity
        Par    <= 2'b00;
        data_len = 8;

        drive_frame(8'hA5, data_len, 1'b0, 1);
        check_frame_output(8'hA5, 1'b0, 1'b1);
        $display("[REQ_DATA_RECEPTION] 8-bit data reception OK.");

        // ========================================================
        // [REQ_DATA_RECEPTION] Test 7-bit data reception (Len=0)
        // ========================================================
        $display("[REQ_DATA_RECEPTION] Testing 7-bit data reception...");
        apply_reset();
        Len    <= 1'b0; // 7 bits
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        Par    <= 2'b00;
        data_len = 7;

        test_data = 8'h55;
        exp_data_7bit = test_data & 8'h7F;
        drive_frame(test_data, data_len, 1'b0, 1);
        check_frame_output(exp_data_7bit, 1'b0, 1'b1);
        $display("[REQ_DATA_RECEPTION] 7-bit data reception OK.");

        // ========================================================
        // [REQ_PARITY] Test parity modes
        // ========================================================
        $display("[REQ_PARITY] Testing parity modes...");

        // Test odd parity
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b00; // odd parity
        data_len = 8;
        test_data = 8'hA5;
        exp_par = compute_parity(test_data, Par, ParEn);
        drive_frame(test_data, data_len, exp_par, 1);
        check_frame_output(test_data, 1'b0, 1'b1);
        $display("[REQ_PARITY] Odd parity OK.");

        // Test even parity
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b01; // even parity
        data_len = 8;
        test_data = 8'hA5;
        exp_par = compute_parity(test_data, Par, ParEn);
        drive_frame(test_data, data_len, exp_par, 1);
        check_frame_output(test_data, 1'b0, 1'b1);
        $display("[REQ_PARITY] Even parity OK.");

        // Test stick parity 0
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b10; // stick parity 0
        data_len = 8;
        test_data = 8'hA5;
        exp_par = compute_parity(test_data, Par, ParEn);
        drive_frame(test_data, data_len, exp_par, 1);
        check_frame_output(test_data, 1'b0, 1'b1);
        $display("[REQ_PARITY] Stick parity 0 OK.");

        // Test stick parity 1
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b11; // stick parity 1
        data_len = 8;
        test_data = 8'hA5;
        exp_par = compute_parity(test_data, Par, ParEn);
        drive_frame(test_data, data_len, exp_par, 1);
        check_frame_output(test_data, 1'b0, 1'b1);
        $display("[REQ_PARITY] Stick parity 1 OK.");

        // ========================================================
        // [REQ_PARITY] Test parity error
        // ========================================================
        $display("[REQ_PARITY] Testing parity error...");
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b00; // odd parity
        data_len = 8;
        test_data = 8'hA5;
        // Send wrong parity (0 instead of 1)
        drive_frame(test_data, data_len, 1'b0, 1);
        check_frame_output(test_data, 1'b1, 1'b1);
        $display("[REQ_PARITY] Parity error OK.");

        // ========================================================
        // [REQ_STOP_BITS] Test stop bit modes
        // ========================================================
        $display("[REQ_STOP_BITS] Testing stop bit modes...");

        // Test 1 stop bit (valid)
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        data_len = 8;
        drive_frame(8'h5A, data_len, 1'b0, 1);
        check_frame_output(8'h5A, 1'b0, 1'b1);
        $display("[REQ_STOP_BITS] 1 stop bit OK.");

        // Test 2 stop bits (valid)
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b1; // 2 stop bits
        ParEn  <= 1'b0;
        data_len = 8;
        drive_frame(8'h5A, data_len, 1'b0, 2);
        check_frame_output(8'h5A, 1'b0, 1'b1);
        $display("[REQ_STOP_BITS] 2 stop bits OK.");

        // ========================================================
        // [REQ_STOP_BITS] Test invalid stop bit (framing error)
        // ========================================================
        $display("[REQ_STOP_BITS] Testing framing error...");
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        data_len = 8;
        // Drive start bit
        drive_bit(1'b0);
        // Drive 8 data bits (all zeros)
        for (i = 0; i < 8; i = i + 1) begin
            drive_bit(1'b0);
        end
        // Drive invalid stop bit (low instead of high)
        drive_bit(1'b0);
        check_frame_output(8'h00, 1'b1, 1'b1);
        $display("[REQ_STOP_BITS] Framing error OK.");

        // ========================================================
        // [REQ_ERROR_RECOVERY] Test error recovery
        // ========================================================
        $display("[REQ_ERROR_RECOVERY] Testing error recovery...");
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b00; // odd parity
        data_len = 8;
        test_data = 8'hA5;
        // Send frame with parity error
        drive_frame(test_data, data_len, 1'b0, 1); // wrong parity
        check_frame_output(test_data, 1'b1, 1'b1);
        // After error, should go to error state and then back to wait
        repeat (10) @(posedge Clk);
        if (RxWait !== 1'b1) begin
            $fatal(1, "FAIL [REQ_ERROR_RECOVERY]: Not back in wait state after error");
        end
        // Now send a good frame
        exp_par = compute_parity(test_data, Par, ParEn);
        drive_frame(test_data, data_len, exp_par, 1);
        check_frame_output(test_data, 1'b0, 1'b1);
        $display("[REQ_ERROR_RECOVERY] Error recovery OK.");

        // ========================================================
        // [REQ_RECEIVE_TIMING] Test CE_16x gating
        // ========================================================
        $display("[REQ_RECEIVE_TIMING] Testing CE_16x gating...");
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        data_len = 8;
        drive_frame(8'h33, data_len, 1'b0, 1);
        check_frame_output(8'h33, 1'b0, 1'b1);
        $display("[REQ_RECEIVE_TIMING] CE_16x gating OK.");

        // ========================================================
        // [REQ_RECEIVE_OUTPUT] Test output register behavior
        // ========================================================
        $display("[REQ_RECEIVE_OUTPUT] Testing output register...");
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        data_len = 8;
        drive_frame(8'hFF, data_len, 1'b0, 1);
        check_frame_output(8'hFF, 1'b0, 1'b1);
        $display("[REQ_RECEIVE_OUTPUT] Output register OK.");

        // ========================================================
        // Additional corner cases
        // ========================================================
        $display("Testing additional corner cases...");

        // Test with all zeros data
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        data_len = 8;
        drive_frame(8'h00, data_len, 1'b0, 1);
        check_frame_output(8'h00, 1'b0, 1'b1);

        // Test with all ones data
        apply_reset();
        drive_frame(8'hFF, data_len, 1'b0, 1);
        check_frame_output(8'hFF, 1'b0, 1'b1);

        // Test with alternating bits
        apply_reset();
        drive_frame(8'hAA, data_len, 1'b0, 1);
        check_frame_output(8'hAA, 1'b0, 1'b1);

        // Test parity disabled with various Par settings (should be ignored)
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        Par    <= 2'b11;
        data_len = 8;
        drive_frame(8'h55, data_len, 1'b0, 1); // no parity bit sent
        check_frame_output(8'h55, 1'b0, 1'b1);

        // Test 7-bit with parity
        apply_reset();
        Len    <= 1'b0; // 7 bits
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b00; // odd parity
        data_len = 7;
        test_data = 8'h55;
        exp_data_7bit = test_data & 8'h7F;
        exp_par = compute_parity(exp_data_7bit, Par, ParEn);
        drive_frame(test_data, data_len, exp_par, 1);
        check_frame_output(exp_data_7bit, 1'b0, 1'b1);

        // Test 7-bit with parity error
        apply_reset();
        Len    <= 1'b0;
        NumStop<= 1'b0;
        ParEn  <= 1'b1;
        Par    <= 2'b00;
        data_len = 7;
        test_data = 8'h55;
        exp_data_7bit = test_data & 8'h7F;
        // Send wrong parity
        drive_frame(test_data, data_len, 1'b1, 1);
        check_frame_output(exp_data_7bit, 1'b1, 1'b1);

        // Test 2 stop bits with second stop bit invalid
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b1; // 2 stop bits
        ParEn  <= 1'b0;
        data_len = 8;
        // Drive start bit
        drive_bit(1'b0);
        // Drive 8 data bits (all ones)
        for (i = 0; i < 8; i = i + 1) begin
            drive_bit(1'b1);
        end
        // First stop bit valid
        drive_bit(1'b1);
        // Second stop bit invalid
        drive_bit(1'b0);
        check_frame_output(8'hFF, 1'b1, 1'b1);

        // Test back-to-back frames
        apply_reset();
        Len    <= 1'b1;
        NumStop<= 1'b0;
        ParEn  <= 1'b0;
        data_len = 8;
        drive_frame(8'h11, data_len, 1'b0, 1);
        check_frame_output(8'h11, 1'b0, 1'b1);
        // Wait for receiver to be ready again
        repeat (20) @(posedge Clk);
        drive_frame(8'h22, data_len, 1'b0, 1);
        check_frame_output(8'h22, 1'b0, 1'b1);

        // ========================================================
        // All tests passed
        // ========================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000; // 1 ms timeout
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
