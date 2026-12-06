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

    // CE_16x generation: one pulse every 16 clock cycles
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(posedge Clk) begin
        CE_16x <= (ce_counter == 4'd15);
    end

    // Task: apply reset
    task apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: wait for a CE_16x pulse (sampling edge)
    task wait_ce();
        do begin
            @(posedge Clk);
        end while (!CE_16x);
    endtask

    // Task: transmit a complete UART frame
    // data: 8-bit data to transmit (LSB first)
    // parity_bit: parity bit value to send (only used if ParEn=1)
    // stop_bits: number of stop bits (1 or 2)
    // inject_parity_error: if 1, flip the parity bit to inject error
    // inject_frame_error: if 1, send wrong stop bit(s) to inject error
    task send_frame(
        input [7:0] data,
        input       parity_bit,
        input [0:0] stop_bits,
        input       inject_parity_error,
        input       inject_frame_error
    );
        integer i;
        reg tx_parity;
        begin
            // Start bit (low)
            RxD <= 1'b0;
            wait_ce();

            // Data bits (LSB first)
            for (i = 0; i < 8; i = i + 1) begin
                RxD <= data[i];
                wait_ce();
            end

            // Parity bit (if enabled)
            if (ParEn) begin
                tx_parity = parity_bit;
                if (inject_parity_error)
                    tx_parity = ~tx_parity;
                RxD <= tx_parity;
                wait_ce();
            end

            // Stop bit(s)
            for (i = 0; i < stop_bits; i = i + 1) begin
                if (inject_frame_error)
                    RxD <= 1'b0;  // wrong stop bit
                else
                    RxD <= 1'b1;  // correct stop bit
                wait_ce();
            end

            // Return to idle (high)
            RxD <= 1'b1;
        end
    endtask

    // Function: compute expected parity
    // Par[1:0]: 00=odd, 01=even, 10=stick 0, 11=stick 1
    function automatic compute_parity(
        input [7:0] data,
        input [1:0] par_mode
    );
        reg parity;
        integer j;
        begin
            parity = 1'b0;
            for (j = 0; j < 8; j = j + 1)
                parity = parity ^ data[j];
            case (par_mode)
                2'b00: compute_parity = ~parity;  // odd
                2'b01: compute_parity = parity;   // even
                2'b10: compute_parity = 1'b0;     // stick 0
                2'b11: compute_parity = 1'b1;     // stick 1
                default: compute_parity = 1'bx;
            endcase
        end
    endfunction

    // Task: check that DUT is in idle/wait state
    task check_idle();
        integer timeout;
        begin
            // Wait for up to 5 CE_16x pulses for the DUT to reach idle/wait state
            timeout = 0;
            while ((RxIdle !== 1'b1 || RxWait !== 1'b1) && timeout < 5) begin
                wait_ce();
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (RxIdle !== 1'b1 || RxWait !== 1'b1)
                $fatal(1, "FAIL: [REQ_PARITY] DUT not in idle/wait state after reset. RxIdle=%b, RxWait=%b",
                       RxIdle, RxWait);
        end
    endtask

    // Task: wait for WE_RHR pulse and check received data
    task wait_we_rhr_and_check(
        input [7:0] expected_data,
        input       expected_error
    );
        integer timeout;
        begin
            // Wait for WE_RHR to go high with timeout
            timeout = 0;
            while (!WE_RHR && timeout < 200) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 200)
                $fatal(1, "FAIL: [REQ_PARITY] Timeout waiting for WE_RHR");
            @(posedge Clk); // let outputs settle
            if (RD[7:0] !== expected_data)
                $fatal(1, "FAIL: [REQ_PARITY] Received data mismatch. Expected 0x%h, got 0x%h",
                       expected_data, RD[7:0]);
            if (RD[8] !== expected_error)
                $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch. Expected %b, got %b",
                       expected_error, RD[8]);
            if (RxError !== expected_error)
                $fatal(1, "FAIL: [REQ_PARITY] RxError output mismatch. Expected %b, got %b",
                       expected_error, RxError);
            // Wait for WE_RHR to go low
            while (WE_RHR) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task: run a single parity test scenario
    task test_parity_scenario(
        input [7:0] data,
        input [1:0] par_mode,
        input       par_en,
        input       inject_parity_error,
        input       inject_frame_error,
        input       expect_error
    );
        reg expected_parity;
        begin
            // Configure DUT
            Len     <= 1'b1;      // 8 data bits
            NumStop <= 1'b0;      // 1 stop bit
            ParEn   <= par_en;
            Par     <= par_mode;
            @(posedge Clk);

            // Compute expected parity
            expected_parity = compute_parity(data, par_mode);

            // Send frame
            send_frame(data, expected_parity, 1, inject_parity_error, inject_frame_error);

            // Wait for result and check
            wait_we_rhr_and_check(data, expect_error);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE_16x = 1'b0;
        Len    = 1'b1;
        NumStop= 1'b0;
        ParEn  = 1'b0;
        Par    = 2'b00;
        RxD    = 1'b1;
        ce_counter = 4'd0;

        // Apply reset
        apply_reset();
        check_idle();

        // --------------------------------------------------------
        // Test 1: Parity disabled
        // --------------------------------------------------------
        $display("Test 1: Parity disabled");
        test_parity_scenario(8'hA5, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 2: Odd parity mode - no error
        // --------------------------------------------------------
        $display("Test 2: Odd parity mode - no error");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 3: Odd parity mode - parity error
        // --------------------------------------------------------
        $display("Test 3: Odd parity mode - parity error");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b00, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 4: Even parity mode - no error
        // --------------------------------------------------------
        $display("Test 4: Even parity mode - no error");
        test_parity_scenario(8'hA5, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 5: Even parity mode - parity error
        // --------------------------------------------------------
        $display("Test 5: Even parity mode - parity error");
        test_parity_scenario(8'hA5, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 6: Stick parity mode 0 - no error
        // --------------------------------------------------------
        $display("Test 6: Stick parity mode 0 - no error");
        test_parity_scenario(8'hA5, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 7: Stick parity mode 0 - parity error
        // --------------------------------------------------------
        $display("Test 7: Stick parity mode 0 - parity error");
        test_parity_scenario(8'hA5, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b10, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 8: Stick parity mode 1 - no error
        // --------------------------------------------------------
        $display("Test 8: Stick parity mode 1 - no error");
        test_parity_scenario(8'hA5, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h5A, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'h00, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        test_parity_scenario(8'hFF, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // Test 9: Stick parity mode 1 - parity error
        // --------------------------------------------------------
        $display("Test 9: Stick parity mode 1 - parity error");
        test_parity_scenario(8'hA5, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h5A, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'h00, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);
        test_parity_scenario(8'hFF, 2'b11, 1'b1, 1'b1, 1'b0, 1'b1);

        // --------------------------------------------------------
        // Test 10: Frame error with parity enabled (odd mode)
        // --------------------------------------------------------
        $display("Test 10: Frame error with parity enabled (odd mode)");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b0, 1'b1, 1'b1);
        test_parity_scenario(8'h5A, 2'b00, 1'b1, 1'b0, 1'b1, 1'b1);

        // --------------------------------------------------------
        // Test 11: Frame error with parity disabled
        // --------------------------------------------------------
        $display("Test 11: Frame error with parity disabled");
        test_parity_scenario(8'hA5, 2'b00, 1'b0, 1'b0, 1'b1, 1'b1);
        test_parity_scenario(8'h5A, 2'b00, 1'b0, 1'b0, 1'b1, 1'b1);

        // --------------------------------------------------------
        // Test 12: Both parity error and frame error
        // --------------------------------------------------------
        $display("Test 12: Both parity error and frame error");
        test_parity_scenario(8'hA5, 2'b00, 1'b1, 1'b1, 1'b1, 1'b1);
        test_parity_scenario(8'h5A, 2'b01, 1'b1, 1'b1, 1'b1, 1'b1);

        // --------------------------------------------------------
        // Test 13: Back-to-back frames with different parity modes
        // --------------------------------------------------------
        $display("Test 13: Back-to-back frames with different parity modes");
        // Send frame with odd parity, no error
        test_parity_scenario(8'h33, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with even parity, no error
        test_parity_scenario(8'h33, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with stick 0, no error
        test_parity_scenario(8'h33, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with stick 1, no error
        test_parity_scenario(8'h33, 2'b11, 1'b1, 1'b0, 1'b0, 1'b0);
        // Send frame with parity disabled
        test_parity_scenario(8'h33, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_PARITY]");
        $finish;
    end

endmodule
