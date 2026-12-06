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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate, pulse every 16 clock cycles
    // CE_16x is asserted for one cycle when counter == 15
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            CE_16x <= 1'b0;
        else
            CE_16x <= (ce_counter == 4'd15);
    end

    // Task: Apply reset
    task apply_reset();
        Rst <= 1'b1;
        RxD <= 1'b1; // idle line
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: Wait for CE_16x pulse
    task wait_ce();
        @(posedge Clk);
        while (!CE_16x) @(posedge Clk);
    endtask

    // Task: Wait for a specific number of CE_16x pulses
    task wait_ce_pulses(input integer count);
        integer i;
        for (i = 0; i < count; i = i + 1) begin
            wait_ce();
        end
    endtask

    // Task: Wait until DUT is idle (RxIdle asserted)
    task wait_idle();
        integer timeout;
        timeout = 0;
        while (!RxIdle && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (!RxIdle) begin
            $fatal(1, "FAIL: [REQ_PARITY] Timeout waiting for RxIdle");
        end
    endtask

    // Task: Transmit a complete UART frame
    // Drives RxD on clock edges where CE_16x is NOT asserted (ce_counter != 15)
    // to avoid race conditions with DUT sampling.
    task transmit_frame(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       stop_bits,
        input       inject_parity_error,
        input       inject_stop_error
    );
        integer i;
        reg parity_bit;
        reg [7:0] data_to_send;
        reg [3:0] bit_count;
        begin
            // Wait for a safe point: just after a CE_16x pulse (counter == 0)
            // This ensures RxD changes happen far from the next sampling edge.
            @(posedge Clk);
            while (ce_counter != 4'd0) @(posedge Clk);

            // Start bit
            RxD <= 1'b0;
            // Wait for next CE_16x pulse (the DUT samples this start bit)
            wait_ce();

            // Data bits (LSB first)
            data_to_send = data_bits;
            bit_count = Len ? 4'd8 : 4'd7;
            for (i = 0; i < bit_count; i = i + 1) begin
                // Change RxD just after CE_16x (counter == 0)
                @(posedge Clk);
                while (ce_counter != 4'd0) @(posedge Clk);
                RxD <= data_to_send[0];
                data_to_send = data_to_send >> 1;
                wait_ce();
            end

            // Parity bit if enabled
            if (parity_en) begin
                // Calculate expected parity
                parity_bit = 1'b0;
                case (parity_type)
                    2'b00: begin // odd parity
                        parity_bit = ^data_bits;
                        parity_bit = ~parity_bit; // odd: make total 1's odd
                    end
                    2'b01: begin // even parity
                        parity_bit = ^data_bits;
                    end
                    2'b10: begin // stick parity 0
                        parity_bit = 1'b0;
                    end
                    2'b11: begin // stick parity 1
                        parity_bit = 1'b1;
                    end
                endcase
                if (inject_parity_error)
                    parity_bit = ~parity_bit;
                // Change RxD just after CE_16x
                @(posedge Clk);
                while (ce_counter != 4'd0) @(posedge Clk);
                RxD <= parity_bit;
                wait_ce();
            end

            // Stop bits
            for (i = 0; i < stop_bits; i = i + 1) begin
                @(posedge Clk);
                while (ce_counter != 4'd0) @(posedge Clk);
                if (i == 0 && inject_stop_error)
                    RxD <= 1'b0;
                else
                    RxD <= 1'b1;
                wait_ce();
            end

            // Return to idle
            @(posedge Clk);
            while (ce_counter != 4'd0) @(posedge Clk);
            RxD <= 1'b1;
        end
    endtask

    // Task: Wait until WE_RHR is asserted (with timeout), then check RD and RxError
    task wait_and_check(
        input [7:0] expected_data,
        input       expected_error,
        input       parity_en,
        input [1:0] parity_type,
        input       stop_bits,
        input       inject_parity_error,
        input       inject_stop_error
    );
        integer timeout;
        reg we_detected;
        begin
            we_detected = 1'b0;
            // Wait for WE_RHR with timeout (200 CE_16x cycles should be plenty)
            for (timeout = 0; timeout < 200; timeout = timeout + 1) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    we_detected = 1'b1;
                    // Check data
                    if (RD[7:0] !== expected_data) begin
                        $fatal(1, "FAIL: [REQ_PARITY] Data mismatch. Expected 0x%02h, got 0x%02h",
                               expected_data, RD[7:0]);
                    end
                    // Check error bit
                    if (RD[8] !== expected_error) begin
                        $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch. Expected %b, got %b",
                               expected_error, RD[8]);
                    end
                    // Check RxError output
                    if (RxError !== expected_error) begin
                        $fatal(1, "FAIL: [REQ_PARITY] RxError output mismatch. Expected %b, got %b",
                               expected_error, RxError);
                    end
                    // Exit the timeout loop
                    timeout = 200;
                end
            end
            if (!we_detected) begin
                $fatal(1, "FAIL: [REQ_PARITY] Timeout waiting for WE_RHR");
            end
            // Wait one more clock to let WE_RHR deassert
            @(posedge Clk);
        end
    endtask

    // Task: Check that no WE_RHR occurs within a timeout
    task check_no_we_rhr(input integer timeout_cycles);
        integer i;
        begin
            for (i = 0; i < timeout_cycles; i = i + 1) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    $fatal(1, "FAIL: [REQ_PARITY] Unexpected WE_RHR assertion");
                end
            end
        end
    endtask

    // Function: Calculate expected parity error
    function automatic bit calc_parity_error(
        input [7:0] data,
        input       parity_en,
        input [1:0] parity_type,
        input       inject_parity_error
    );
        reg parity_bit;
        reg expected_parity;
        begin
            if (!parity_en) begin
                calc_parity_error = 1'b0;
            end else begin
                case (parity_type)
                    2'b00: expected_parity = ~(^data); // odd
                    2'b01: expected_parity = ^data;    // even
                    2'b10: expected_parity = 1'b0;     // stick 0
                    2'b11: expected_parity = 1'b1;     // stick 1
                    default: expected_parity = 1'b0;
                endcase
                parity_bit = expected_parity;
                if (inject_parity_error)
                    parity_bit = ~parity_bit;
                calc_parity_error = (parity_bit !== expected_parity);
            end
        end
    endfunction

    // Function: Calculate expected stop error
    function automatic bit calc_stop_error(
        input inject_stop_error
    );
        begin
            calc_stop_error = inject_stop_error;
        end
    endfunction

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
        ce_counter = 4'd0;

        // Apply reset
        apply_reset();

        // Wait for idle state
        wait_idle();

        // ============================================
        // Test 1: Parity disabled, 8-bit data, 1 stop bit
        // ============================================
        $display("Test 1: Parity disabled, 8-bit data, 1 stop bit");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'hA5, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 2: Parity disabled, 7-bit data, 1 stop bit
        // ============================================
        $display("Test 2: Parity disabled, 7-bit data, 1 stop bit");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'h55, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b0, 1'b0, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 3: Odd parity, no error, 8-bit data
        // ============================================
        $display("Test 3: Odd parity, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0xA5 = 10100101, has 4 ones, odd parity bit = 1
                transmit_frame(8'hA5, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 4: Odd parity, with error, 8-bit data
        // ============================================
        $display("Test 4: Odd parity, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 5: Even parity, no error, 8-bit data
        // ============================================
        $display("Test 5: Even parity, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0xA5 = 10100101, has 4 ones, even parity bit = 0
                transmit_frame(8'hA5, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 6: Even parity, with error, 8-bit data
        // ============================================
        $display("Test 6: Even parity, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 7: Stick parity 0, no error, 8-bit data
        // ============================================
        $display("Test 7: Stick parity 0, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b10;     // stick parity 0
        fork
            begin
                // Stick 0: parity bit always 0
                transmit_frame(8'hA5, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 8: Stick parity 0, with error, 8-bit data
        // ============================================
        $display("Test 8: Stick parity 0, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b10;     // stick parity 0
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b10, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b10, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 9: Stick parity 1, no error, 8-bit data
        // ============================================
        $display("Test 9: Stick parity 1, no error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b11;     // stick parity 1
        fork
            begin
                // Stick 1: parity bit always 1
                transmit_frame(8'hA5, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b0, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 10: Stick parity 1, with error, 8-bit data
        // ============================================
        $display("Test 10: Stick parity 1, with error, 8-bit data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b11;     // stick parity 1
        fork
            begin
                transmit_frame(8'hA5, 1'b1, 2'b11, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hA5, 1'b1, 1'b1, 2'b11, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 11: Odd parity, 7-bit data, no error
        // ============================================
        $display("Test 11: Odd parity, 7-bit data, no error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0x55 = 1010101 (7 bits), has 4 ones, odd parity bit = 1
                transmit_frame(8'h55, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 12: Odd parity, 7-bit data, with error
        // ============================================
        $display("Test 12: Odd parity, 7-bit data, with error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                transmit_frame(8'h55, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 13: Even parity, 7-bit data, no error
        // ============================================
        $display("Test 13: Even parity, 7-bit data, no error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0x55 = 1010101 (7 bits), has 4 ones, even parity bit = 0
                transmit_frame(8'h55, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b0, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 14: Even parity, 7-bit data, with error
        // ============================================
        $display("Test 14: Even parity, 7-bit data, with error");
        Len <= 1'b0;      // 7 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                transmit_frame(8'h55, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'h55, 1'b1, 1'b1, 2'b01, 1, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 15: Parity disabled, 2 stop bits, no error
        // ============================================
        $display("Test 15: Parity disabled, 2 stop bits, no error");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'hC3, 1'b0, 2'b00, 2, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hC3, 1'b0, 1'b0, 2'b00, 2, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 16: Parity enabled, 2 stop bits, no error
        // ============================================
        $display("Test 16: Parity enabled, 2 stop bits, no error");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0xC3 = 11000011, has 4 ones, even parity bit = 0
                transmit_frame(8'hC3, 1'b1, 2'b01, 2, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hC3, 1'b0, 1'b1, 2'b01, 2, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 17: Parity error with 2 stop bits
        // ============================================
        $display("Test 17: Parity error with 2 stop bits");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b1;  // 2 stop bits
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                transmit_frame(8'hC3, 1'b1, 2'b01, 2, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'hC3, 1'b1, 1'b1, 2'b01, 2, 1'b1, 1'b0);
            end
        join

        // ============================================
        // Test 18: Stop error with parity disabled
        // ============================================
        $display("Test 18: Stop error with parity disabled");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b0;    // parity disabled
        Par <= 2'b00;
        fork
            begin
                transmit_frame(8'h3C, 1'b0, 2'b00, 1, 1'b0, 1'b1);
            end
            begin
                wait_and_check(8'h3C, 1'b1, 1'b0, 2'b00, 1, 1'b0, 1'b1);
            end
        join

        // ============================================
        // Test 19: Stop error with parity enabled
        // ============================================
        $display("Test 19: Stop error with parity enabled");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0x3C = 00111100, has 4 ones, odd parity bit = 1
                transmit_frame(8'h3C, 1'b1, 2'b00, 1, 1'b0, 1'b1);
            end
            begin
                wait_and_check(8'h3C, 1'b1, 1'b1, 2'b00, 1, 1'b0, 1'b1);
            end
        join

        // ============================================
        // Test 20: Both parity and stop error
        // ============================================
        $display("Test 20: Both parity and stop error");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                transmit_frame(8'h3C, 1'b1, 2'b00, 1, 1'b1, 1'b1);
            end
            begin
                wait_and_check(8'h3C, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b1);
            end
        join

        // ============================================
        // Test 21: All zero data with odd parity
        // ============================================
        $display("Test 21: All zero data with odd parity");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        fork
            begin
                // 0x00 has 0 ones, odd parity bit = 1
                transmit_frame(8'h00, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h00, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 22: All ones data with even parity
        // ============================================
        $display("Test 22: All ones data with even parity");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b01;     // even parity
        fork
            begin
                // 0xFF has 8 ones, even parity bit = 0
                transmit_frame(8'hFF, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hFF, 1'b0, 1'b1, 2'b01, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 23: Stick parity 0 with all ones data
        // ============================================
        $display("Test 23: Stick parity 0 with all ones data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b10;     // stick parity 0
        fork
            begin
                transmit_frame(8'hFF, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'hFF, 1'b0, 1'b1, 2'b10, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 24: Stick parity 1 with all zeros data
        // ============================================
        $display("Test 24: Stick parity 1 with all zeros data");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b11;     // stick parity 1
        fork
            begin
                transmit_frame(8'h00, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h00, 1'b0, 1'b1, 2'b11, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // Test 25: Multiple frames back-to-back
        // ============================================
        $display("Test 25: Multiple frames back-to-back");
        Len <= 1'b1;      // 8 bits
        NumStop <= 1'b0;  // 1 stop bit
        ParEn <= 1'b1;    // parity enabled
        Par <= 2'b00;     // odd parity
        // Frame 1: no error
        fork
            begin
                transmit_frame(8'h12, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h12, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join
        // Frame 2: parity error
        fork
            begin
                transmit_frame(8'h34, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
            begin
                wait_and_check(8'h34, 1'b1, 1'b1, 2'b00, 1, 1'b1, 1'b0);
            end
        join
        // Frame 3: no error
        fork
            begin
                transmit_frame(8'h56, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
            begin
                wait_and_check(8'h56, 1'b0, 1'b1, 2'b00, 1, 1'b0, 1'b0);
            end
        join

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PARITY]");
        $finish;
    end

endmodule
