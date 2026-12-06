`timescale 1ns / 1ps

module tb_REQ_STOP_BITS;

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

    // CE_16x generation: single-cycle pulse every 16 clock cycles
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

    // Task: wait for N CE_16x pulses
    // Drives RxD after the CE_16x pulse and waits for the next CE_16x pulse,
    // ensuring stable data at sample time.
    task automatic wait_ce_pulses(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            while (!CE_16x) @(posedge Clk);
            // CE_16x is high now; DUT samples on this edge
            // Advance past this cycle
            @(posedge Clk);
        end
    endtask

    // Task: apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: send a complete UART frame
    // Drives RxD immediately after each CE_16x pulse so the value
    // is stable for the full 16-cycle interval before the next sample.
    task automatic send_frame(
        input [7:0] data_bits,
        input       parity_bit,
        input [1:0] stop_bits,
        input       data_len       // 0: 7 bits, 1: 8 bits
    );
        integer i;
        reg [7:0] bits_to_send;
        integer   num_data_bits;
        begin
            num_data_bits = data_len ? 8 : 7;
            bits_to_send = data_bits;

            // Start bit (low)
            RxD <= 1'b0;
            wait_ce_pulses(16);

            // Data bits (LSB first)
            for (i = 0; i < num_data_bits; i++) begin
                RxD <= bits_to_send[i];
                wait_ce_pulses(16);
            end

            // Parity bit (if enabled)
            if (ParEn) begin
                RxD <= parity_bit;
                wait_ce_pulses(16);
            end

            // Stop bit(s)
            for (i = 0; i < stop_bits; i++) begin
                RxD <= 1'b1;  // valid stop bit is high
                wait_ce_pulses(16);
            end

            // Return to idle (high) and allow DUT to process
            RxD <= 1'b1;
            // Wait additional time for DUT to complete stop bit processing
            // and assert WE_RHR. The DUT may need several clock cycles
            // after the final stop bit sample to register the output.
            wait_ce_pulses(2);
        end
    endtask

    // Task: send a frame with invalid first stop bit (low instead of high)
    task automatic send_frame_invalid_stop(
        input [7:0] data_bits,
        input       parity_bit,
        input [1:0] stop_bits,    // total stop bits to attempt
        input       data_len
    );
        integer i;
        reg [7:0] bits_to_send;
        integer   num_data_bits;
        begin
            num_data_bits = data_len ? 8 : 7;
            bits_to_send = data_bits;

            // Start bit
            RxD <= 1'b0;
            wait_ce_pulses(16);

            // Data bits
            for (i = 0; i < num_data_bits; i++) begin
                RxD <= bits_to_send[i];
                wait_ce_pulses(16);
            end

            // Parity bit
            if (ParEn) begin
                RxD <= parity_bit;
                wait_ce_pulses(16);
            end

            // First stop bit: drive low (invalid)
            RxD <= 1'b0;
            wait_ce_pulses(16);

            // Remaining stop bits (if any): drive high
            for (i = 1; i < stop_bits; i++) begin
                RxD <= 1'b1;
                wait_ce_pulses(16);
            end

            // Return to idle
            RxD <= 1'b1;
            // Wait additional time for DUT to process error
            wait_ce_pulses(2);
        end
    endtask

    // Task: wait until RxIdle is asserted, with timeout
    task automatic wait_idle();
        integer timeout;
        timeout = 0;
        while (!RxIdle && timeout < 20000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20000) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Timeout waiting for RxIdle");
        end
    endtask

    // Task: wait for WE_RHR with timeout
    task automatic wait_we_rhr();
        integer timeout;
        timeout = 0;
        while (!WE_RHR && timeout < 20000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 20000) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] Timeout waiting for WE_RHR");
        end
    endtask

    // Function: compute expected parity
    function automatic bit compute_parity(
        input [7:0] data,
        input       data_len,
        input [1:0] par_type,
        input       par_en
    );
        reg [7:0] effective_data;
        reg       xor_result;
        integer   i;
        begin
            if (!par_en) begin
                compute_parity = 1'b0;
            end else begin
                effective_data = data_len ? data : {1'b0, data[6:0]};
                xor_result = ^effective_data;
                case (par_type)
                    2'b00: compute_parity = ~xor_result;  // odd parity
                    2'b01: compute_parity = xor_result;   // even parity
                    2'b10: compute_parity = 1'b0;         // stick parity 0
                    2'b11: compute_parity = 1'b1;         // stick parity 1
                    default: compute_parity = 1'b0;
                endcase
            end
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Rst     = 1'b0;
        RxD     = 1'b1;
        Len     = 1'b1;   // 8-bit data
        NumStop = 1'b0;   // 1 stop bit
        ParEn   = 1'b0;   // no parity
        Par     = 2'b00;

        // Apply reset
        apply_reset();

        // Wait for idle state
        wait_idle();

        // =============================================
        // Test 1: one_stop_mode (NumStop=0)
        // =============================================
        $display("Test 1: one_stop_mode (NumStop=0)");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b1;  // 8-bit data

        send_frame(8'hA5, 1'b0, 1, 1'b1);
        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: RxError asserted for valid frame");
        end
        if (RD[8] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: Error bit in RD[8] is set");
        end
        if (RD[7:0] !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] one_stop_mode: Data mismatch. Expected 0xA5, got 0x%h", RD[7:0]);
        end

        wait_idle();
        $display("Test 1 PASSED");

        // =============================================
        // Test 2: two_stop_mode (NumStop=1)
        // =============================================
        $display("Test 2: two_stop_mode (NumStop=1)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame(8'h3C, 1'b0, 2, 1'b1);
        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: RxError asserted for valid frame");
        end
        if (RD[8] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: Error bit in RD[8] is set");
        end
        if (RD[7:0] !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] two_stop_mode: Data mismatch. Expected 0x3C, got 0x%h", RD[7:0]);
        end

        wait_idle();
        $display("Test 2 PASSED");

        // =============================================
        // Test 3: first_stop_state (verify RxStop during first stop bit)
        // =============================================
        $display("Test 3: first_stop_state (RxStop asserted during first stop bit)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Use send_frame but check RxStop mid-frame
        // Start bit
        RxD <= 1'b0;
        wait_ce_pulses(16);

        // 8 data bits
        for (int i = 0; i < 8; i++) begin
            RxD <= (i % 2 == 0) ? 1'b1 : 1'b0;
            wait_ce_pulses(16);
        end

        // First stop bit
        RxD <= 1'b1;
        // Wait a few CE pulses to enter stop state, then check
        wait_ce_pulses(2);
        if (!RxStop) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] first_stop_state: RxStop not asserted during first stop bit");
        end

        // Complete the frame
        wait_ce_pulses(14);  // finish first stop bit
        // Second stop bit
        RxD <= 1'b1;
        wait_ce_pulses(16);

        // Allow DUT to process
        RxD <= 1'b1;
        wait_ce_pulses(2);

        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] first_stop_state: RxError asserted for valid frame");
        end

        wait_idle();
        $display("Test 3 PASSED");

        // =============================================
        // Test 4: second_stop_state (verify RxStop during second stop bit)
        // =============================================
        $display("Test 4: second_stop_state (RxStop asserted during second stop bit)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Start bit
        RxD <= 1'b0;
        wait_ce_pulses(16);

        // 8 data bits
        for (int i = 0; i < 8; i++) begin
            RxD <= 1'b0;
            wait_ce_pulses(16);
        end

        // First stop bit
        RxD <= 1'b1;
        wait_ce_pulses(16);

        // Second stop bit - check RxStop is still asserted
        RxD <= 1'b1;
        wait_ce_pulses(2);
        if (!RxStop) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] second_stop_state: RxStop not asserted during second stop bit");
        end

        // Complete the frame
        wait_ce_pulses(14);

        // Allow DUT to process
        RxD <= 1'b1;
        wait_ce_pulses(2);

        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] second_stop_state: RxError asserted for valid frame");
        end

        wait_idle();
        $display("Test 4 PASSED");

        // =============================================
        // Test 5: valid_stop (one stop bit mode, valid stop)
        // =============================================
        $display("Test 5: valid_stop (one stop bit, valid high)");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b0;  // 7-bit data

        send_frame(8'h55, 1'b0, 1, 1'b0);
        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: RxError asserted for valid stop bit");
        end
        if (RD[8] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: Error bit set for valid stop");
        end
        if (RD[6:0] !== 7'h55) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop: Data mismatch in 7-bit mode. Expected 0x55, got 0x%h", RD[6:0]);
        end

        wait_idle();
        $display("Test 5 PASSED");

        // =============================================
        // Test 6: valid_stop (two stop bit mode, both valid)
        // =============================================
        $display("Test 6: valid_stop (two stop bits, both valid)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame(8'hFF, 1'b0, 2, 1'b1);
        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop (2 stop bits): RxError asserted");
        end
        if (RD[8] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop (2 stop bits): Error bit set");
        end
        if (RD[7:0] !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] valid_stop (2 stop bits): Data mismatch");
        end

        wait_idle();
        $display("Test 6 PASSED");

        // =============================================
        // Test 7: invalid_stop (one stop bit mode, stop bit low)
        // =============================================
        $display("Test 7: invalid_stop (one stop bit, low)");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame_invalid_stop(8'hAA, 1'b0, 1, 1'b1);
        wait_we_rhr();

        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (1 stop): RxError not asserted for invalid stop bit");
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (1 stop): Error bit RD[8] not set");
        end

        // After error, DUT may need a new frame to return to idle
        // Send a dummy valid frame to clear error state
        send_frame(8'h00, 1'b0, 1, 1'b1);
        wait_we_rhr();
        wait_idle();
        $display("Test 7 PASSED");

        // =============================================
        // Test 8: invalid_stop (two stop bit mode, first stop bit low)
        // =============================================
        $display("Test 8: invalid_stop (two stop bits, first stop bit low)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame_invalid_stop(8'h55, 1'b0, 2, 1'b1);
        wait_we_rhr();

        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, first low): RxError not asserted");
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, first low): Error bit not set");
        end

        // Clear error state with valid frame
        send_frame(8'h00, 1'b0, 2, 1'b1);
        wait_we_rhr();
        wait_idle();
        $display("Test 8 PASSED");

        // =============================================
        // Test 9: invalid_stop (two stop bit mode, second stop bit low)
        // =============================================
        $display("Test 9: invalid_stop (two stop bits, second stop bit low)");
        NumStop = 1'b1;
        ParEn   = 1'b0;
        Len     = 1'b1;

        // Manually send frame: valid first stop, invalid second stop
        RxD <= 1'b0;  // start
        wait_ce_pulses(16);
        // 8 data bits
        for (int i = 0; i < 8; i++) begin
            RxD <= 1'b1;
            wait_ce_pulses(16);
        end
        // First stop bit (valid)
        RxD <= 1'b1;
        wait_ce_pulses(16);
        // Second stop bit (invalid - low)
        RxD <= 1'b0;
        wait_ce_pulses(16);
        RxD <= 1'b1;
        // Allow DUT to process
        wait_ce_pulses(2);

        wait_we_rhr();

        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, second low): RxError not asserted");
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop (2 stop, second low): Error bit not set");
        end

        // Clear error state
        send_frame(8'h00, 1'b0, 2, 1'b1);
        wait_we_rhr();
        wait_idle();
        $display("Test 9 PASSED");

        // =============================================
        // Test 10: invalid_stop with parity enabled
        // =============================================
        $display("Test 10: invalid_stop with parity enabled");
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b01;  // even parity
        Len     = 1'b1;

        // Data = 0x33 (00110011), even parity = 0 (4 ones)
        send_frame_invalid_stop(8'h33, 1'b0, 1, 1'b1);
        wait_we_rhr();

        if (!RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop with parity: RxError not asserted");
        end
        if (RD[8] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] invalid_stop with parity: Error bit not set");
        end

        // Clear error state
        send_frame(8'h00, 1'b0, 1, 1'b1);
        wait_we_rhr();
        wait_idle();
        $display("Test 10 PASSED");

        // =============================================
        // Test 11: Verify RxStop deasserts after stop phase
        // =============================================
        $display("Test 11: RxStop deassertion after stop phase");
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Len     = 1'b1;

        send_frame(8'h00, 1'b0, 1, 1'b1);
        wait_we_rhr();

        // After WE_RHR, we should transition out of stop state
        @(posedge Clk);
        if (RxStop) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] RxStop still asserted after frame completion");
        end

        wait_idle();
        $display("Test 11 PASSED");

        // =============================================
        // Test 12: One stop mode with 7-bit data and parity
        // =============================================
        $display("Test 12: One stop mode, 7-bit data, odd parity");
        NumStop = 1'b0;
        ParEn   = 1'b1;
        Par     = 2'b00;  // odd parity
        Len     = 1'b0;   // 7-bit data

        // Data = 0x55 (1010101 in 7 bits, 4 ones) -> odd parity = 1
        send_frame(8'h55, 1'b1, 1, 1'b0);
        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] one stop, 7-bit, odd parity: RxError asserted for valid frame");
        end
        if (RD[8] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] one stop, 7-bit, odd parity: Error bit set");
        end
        if (RD[6:0] !== 7'h55) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] one stop, 7-bit, odd parity: Data mismatch");
        end

        wait_idle();
        $display("Test 12 PASSED");

        // =============================================
        // Test 13: Two stop mode with stick parity
        // =============================================
        $display("Test 13: Two stop mode, stick parity 0");
        NumStop = 1'b1;
        ParEn   = 1'b1;
        Par     = 2'b10;  // stick parity 0
        Len     = 1'b1;

        send_frame(8'hAA, 1'b0, 2, 1'b1);
        wait_we_rhr();

        if (RxError) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] two stop, stick parity 0: RxError asserted for valid frame");
        end
        if (RD[8] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STOP_BITS] two stop, stick parity 0: Error bit set");
        end

        wait_idle();
        $display("Test 13 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end

endmodule
