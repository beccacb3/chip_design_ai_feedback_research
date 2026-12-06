module tb_REQ_RECEIVE_TIMING;

    // DUT ports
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

    // Instantiate DUT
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

    // Clock generation: 50% duty cycle, period 10 time units
    always #5 Clk = ~Clk;

    // Test control
    integer test_num;
    integer i;
    reg [7:0] expected_data;

    // Task: Apply reset and wait for stable state
    task automatic apply_reset;
        begin
            Rst     <= 1'b1;
            CE_16x  <= 1'b0;
            RxD     <= 1'b1; // idle line
            Len     <= 1'b0;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;
            @(posedge Clk);
            @(posedge Clk);
            Rst     <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task: Wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Function: Compute XOR parity over masked data
    function automatic reg compute_xor_parity(input [7:0] data, input reg is_7bit);
        reg [7:0] masked;
        integer k;
        reg result;
        begin
            if (is_7bit)
                masked = data & 8'h7F;
            else
                masked = data;
            result = 1'b0;
            for (k = 0; k < 8; k = k + 1) begin
                result = result ^ masked[k];
            end
            compute_xor_parity = result;
        end
    endfunction

    // Task: Send a complete UART frame with proper CE_16x pulsing
    // Each bit lasts 16 clock cycles with CE_16x asserted on each cycle
    task automatic send_frame(
        input [7:0] data,
        input       parity_en,
        input [1:0] parity_type,
        input       num_stop,
        input       len
    );
        reg parity_bit;
        reg [7:0] data_bits;
        integer bit_count;
        integer j;
        reg is_7bit;
        reg xor_result;
        begin
            // Determine number of data bits
            if (len == 1'b0) begin
                bit_count = 7;
                is_7bit = 1'b1;
            end else begin
                bit_count = 8;
                is_7bit = 1'b0;
            end

            data_bits = data;

            // Calculate parity bit
            if (parity_en) begin
                xor_result = compute_xor_parity(data_bits, is_7bit);
                case (parity_type)
                    2'b00: parity_bit = ~xor_result;  // odd parity
                    2'b01: parity_bit =  xor_result;  // even parity
                    2'b10: parity_bit = 1'b0;         // stick 0
                    2'b11: parity_bit = 1'b1;         // stick 1
                    default: parity_bit = 1'b0;
                endcase
            end else begin
                parity_bit = 1'b0; // not used
            end

            // Start bit (low) - 16 CE_16x pulses
            RxD <= 1'b0;
            for (j = 0; j < 16; j = j + 1) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Data bits (LSB first) - 16 CE_16x pulses each
            for (j = 0; j < bit_count; j = j + 1) begin
                RxD <= data_bits[j];
                repeat (16) begin
                    CE_16x <= 1'b1;
                    @(posedge Clk);
                    CE_16x <= 1'b0;
                    @(posedge Clk);
                end
            end

            // Parity bit (if enabled) - 16 CE_16x pulses
            if (parity_en) begin
                RxD <= parity_bit;
                repeat (16) begin
                    CE_16x <= 1'b1;
                    @(posedge Clk);
                    CE_16x <= 1'b0;
                    @(posedge Clk);
                end
            end

            // First stop bit - 16 CE_16x pulses
            RxD <= 1'b1;
            repeat (16) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Second stop bit (if num_stop=1) - 16 CE_16x pulses
            if (num_stop == 1'b1) begin
                RxD <= 1'b1;
                repeat (16) begin
                    CE_16x <= 1'b1;
                    @(posedge Clk);
                    CE_16x <= 1'b0;
                    @(posedge Clk);
                end
            end

            // Return to idle
            RxD    <= 1'b1;
            CE_16x <= 1'b0;
        end
    endtask

    // Task: Check that DUT is in valid post-reset state (waiting for start bit)
    task automatic check_post_reset;
        begin
            @(posedge Clk);
            // After reset, the receiver should be waiting for a start bit
            // RxWait indicates waiting for start bit; RxIdle may be a separate state
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Expected RxWait=1 after reset (waiting for start bit). RxWait=%b, RxIdle=%b", RxWait, RxIdle);
            end
        end
    endtask

    // Task: Test sampling enabled - CE_16x active during frame reception
    task automatic test_sampling_enabled;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Sampling enabled - CE_16x active during frame reception", test_num);

            // Configure: 8 data bits, 1 stop bit, no parity
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            data_sent     = 8'hA5; // 10100101
            expected_data = data_sent;

            // Send frame
            send_frame(data_sent, 1'b0, 2'b00, 1'b0, 1'b1);

            // Wait for reception to complete
            wait_clks(50);

            // Check that data was received correctly
            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after frame reception");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received data mismatch. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly");
            end
            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test sampling disabled (CE_16x low) - FSM should not advance
    task automatic test_sampling_disabled;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Sampling disabled - CE_16x inactive, FSM should not advance", test_num);

            // Reset DUT
            apply_reset();
            check_post_reset();

            // Configure
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Drive start bit but keep CE_16x low
            RxD    <= 1'b0;
            CE_16x <= 1'b0;
            wait_clks(50);

            // FSM should still be waiting because CE_16x was not asserted
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x. RxWait=%b, RxIdle=%b", RxWait, RxIdle);
            end

            // Now assert CE_16x and verify FSM can start
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
            wait_clks(5);
            // After one CE_16x pulse with start bit, FSM should move to start state
            if (RxStart !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not detect start bit after CE_16x pulse. RxStart=%b", RxStart);
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test terminal count behavior
    task automatic test_terminal_count;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Terminal count - bit counter reaches max and triggers state transitions", test_num);

            apply_reset();
            check_post_reset();

            // Configure: 8 data bits, 1 stop bit, no parity
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            data_sent     = 8'h55; // alternating bits
            expected_data = data_sent;

            // Send frame
            send_frame(data_sent, 1'b0, 2'b00, 1'b0, 1'b1);

            // Wait for reception
            wait_clks(50);

            // Verify data
            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after frame with terminal count");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch after terminal count. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end

            // Test with 7-bit data
            apply_reset();
            Len     <= 1'b0; // 7 bits
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            data_sent     = 8'h33; // only lower 7 bits used: 0110011
            expected_data = data_sent & 8'h7F;

            send_frame(data_sent, 1'b0, 2'b00, 1'b0, 1'b0);

            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 7-bit frame");
            end
            if (RD[6:0] !== expected_data[6:0]) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] 7-bit data mismatch. Expected 0x%h, got 0x%h", expected_data[6:0], RD[6:0]);
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test FSM enabled/disabled via CE_RxSM (derived from CE_16x and state)
    task automatic test_fsm_enabled;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: FSM enabled - CE_RxSM controls state machine advancement", test_num);

            apply_reset();
            check_post_reset();

            // Configure: 8 data bits, 1 stop bit, no parity
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame normally
            data_sent     = 8'hC3;
            expected_data = data_sent;
            send_frame(data_sent, 1'b0, 2'b00, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted when FSM enabled");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch when FSM enabled. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end

            // Now test that without CE_16x, FSM does not advance even with data on line
            apply_reset();
            check_post_reset();

            RxD    <= 1'b0; // start bit
            CE_16x <= 1'b0;
            wait_clks(100);

            // FSM should remain waiting
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x (FSM not enabled). RxWait=%b", RxWait);
            end

            // Now enable CE_16x and verify FSM starts
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
            wait_clks(5);
            if (RxStart !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not start after CE_16x enabled");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test CE_16x pulsing during frame
    task automatic test_ce16x_pulsing;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: CE_16x pulsing - verify correct sampling with intermittent CE_16x", test_num);

            apply_reset();
            check_post_reset();

            // Configure: 8 data bits, 1 stop bit, no parity
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            data_sent     = 8'h96;
            expected_data = data_sent;

            // Send frame with normal CE_16x pulsing (16 pulses per bit)
            send_frame(data_sent, 1'b0, 2'b00, 1'b0, 1'b1);

            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with CE_16x pulsing");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch with CE_16x pulsing. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test multiple consecutive frames
    task automatic test_multiple_frames;
        reg [7:0] data_sent1;
        reg [7:0] data_sent2;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Multiple consecutive frames", test_num);

            apply_reset();
            check_post_reset();

            // Configure: 8 data bits, 1 stop bit, no parity
            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // First frame
            data_sent1    = 8'hAA;
            expected_data = data_sent1;
            send_frame(data_sent1, 1'b0, 2'b00, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for first frame");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] First frame data mismatch. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end

            // Second frame
            data_sent2    = 8'h55;
            expected_data = data_sent2;
            send_frame(data_sent2, 1'b0, 2'b00, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for second frame");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Second frame data mismatch. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test parity enabled with CE_16x timing
    task automatic test_parity_with_timing;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Parity enabled with CE_16x timing", test_num);

            // Test odd parity
            apply_reset();
            check_post_reset();

            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b1;
            Par     <= 2'b00; // odd parity

            data_sent     = 8'h0F; // 00001111 -> odd parity: number of 1s is 4 (even), so parity bit = 1
            expected_data = data_sent;

            send_frame(data_sent, 1'b1, 2'b00, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with odd parity");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch with odd parity. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Parity error bit set unexpectedly for correct odd parity");
            end

            // Test even parity
            apply_reset();
            Par <= 2'b01; // even parity

            data_sent     = 8'h0F; // even parity: number of 1s is 4 (even), so parity bit = 0
            expected_data = data_sent;

            send_frame(data_sent, 1'b1, 2'b01, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with even parity");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch with even parity. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Parity error bit set unexpectedly for correct even parity");
            end

            // Test stick parity 0
            apply_reset();
            Par <= 2'b10; // stick 0

            data_sent     = 8'hFF;
            expected_data = data_sent;

            send_frame(data_sent, 1'b1, 2'b10, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with stick 0 parity");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch with stick 0 parity. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Parity error bit set unexpectedly for correct stick 0 parity");
            end

            // Test stick parity 1
            apply_reset();
            Par <= 2'b11; // stick 1

            data_sent     = 8'h00;
            expected_data = data_sent;

            send_frame(data_sent, 1'b1, 2'b11, 1'b0, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with stick 1 parity");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch with stick 1 parity. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Parity error bit set unexpectedly for correct stick 1 parity");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test two stop bits with CE_16x timing
    task automatic test_two_stop_bits;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Two stop bits with CE_16x timing", test_num);

            apply_reset();
            check_post_reset();

            Len     <= 1'b1;
            NumStop <= 1'b1; // 2 stop bits
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            data_sent     = 8'h3C;
            expected_data = data_sent;

            send_frame(data_sent, 1'b0, 2'b00, 1'b1, 1'b1);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted with 2 stop bits");
            end
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch with 2 stop bits. Expected 0x%h, got 0x%h", expected_data, RD[7:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly with correct 2 stop bits");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test framing error (stop bit not high)
    task automatic test_framing_error;
        reg [7:0] data_sent;
        integer j;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Framing error detection with CE_16x timing", test_num);

            apply_reset();
            check_post_reset();

            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Send a frame with bad stop bit (low instead of high)
            data_sent     = 8'h77;
            expected_data = data_sent;

            // Manually send frame with bad stop bit
            // Start bit
            RxD <= 1'b0;
            for (j = 0; j < 16; j = j + 1) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Data bits
            for (j = 0; j < 8; j = j + 1) begin
                RxD <= data_sent[j];
                repeat (16) begin
                    CE_16x <= 1'b1;
                    @(posedge Clk);
                    CE_16x <= 1'b0;
                    @(posedge Clk);
                end
            end

            // Bad stop bit (low)
            RxD <= 1'b0;
            repeat (16) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Return to idle
            RxD    <= 1'b1;
            CE_16x <= 1'b0;

            wait_clks(50);

            // Check that error was detected
            if (RxError !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxError not asserted for framing error");
            end
            if (RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit in RD not set for framing error");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test parity error
    task automatic test_parity_error;
        reg [7:0] data_sent;
        integer j;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Parity error detection with CE_16x timing", test_num);

            apply_reset();
            check_post_reset();

            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b1;
            Par     <= 2'b00; // odd parity

            // Send data with wrong parity bit
            data_sent     = 8'h0F; // 4 ones -> odd parity should be 1, but we'll send 0
            expected_data = data_sent;

            // Manually send frame with wrong parity
            // Start bit
            RxD <= 1'b0;
            for (j = 0; j < 16; j = j + 1) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Data bits
            for (j = 0; j < 8; j = j + 1) begin
                RxD <= data_sent[j];
                repeat (16) begin
                    CE_16x <= 1'b1;
                    @(posedge Clk);
                    CE_16x <= 1'b0;
                    @(posedge Clk);
                end
            end

            // Wrong parity bit (send 0 instead of 1)
            RxD <= 1'b0;
            repeat (16) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Stop bit
            RxD <= 1'b1;
            repeat (16) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            RxD    <= 1'b1;
            CE_16x <= 1'b0;

            wait_clks(50);

            // Check that parity error was detected
            if (RxError !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxError not asserted for parity error");
            end
            if (RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit in RD not set for parity error");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test reset during reception
    task automatic test_reset_during_reception;
        integer j;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Reset during reception", test_num);

            apply_reset();
            check_post_reset();

            Len     <= 1'b1;
            NumStop <= 1'b0;
            ParEn   <= 1'b0;
            Par     <= 2'b00;

            // Start sending a frame
            RxD <= 1'b0; // start bit
            for (j = 0; j < 8; j = j + 1) begin
                CE_16x <= 1'b1;
                @(posedge Clk);
                CE_16x <= 1'b0;
                @(posedge Clk);
            end

            // Assert reset in the middle
            Rst <= 1'b1;
            @(posedge Clk);
            @(posedge Clk);
            Rst <= 1'b0;
            @(posedge Clk);

            // Check that FSM is back to waiting for start bit
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not waiting for start bit after reset during reception. RxWait=%b", RxWait);
            end

            // Verify that WE_RHR is not asserted
            if (WE_RHR !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR asserted after reset during reception");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Task: Test 7-bit data with parity and 2 stop bits
    task automatic test_7bit_parity_2stop;
        reg [7:0] data_sent;
        begin
            test_num = test_num + 1;
            $display("Test %0d: 7-bit data with parity and 2 stop bits", test_num);

            apply_reset();
            check_post_reset();

            Len     <= 1'b0; // 7 bits
            NumStop <= 1'b1; // 2 stop bits
            ParEn   <= 1'b1;
            Par     <= 2'b01; // even parity

            data_sent     = 8'h55; // lower 7 bits: 1010101 (4 ones) -> even parity bit = 0
            expected_data = data_sent & 8'h7F;

            send_frame(data_sent, 1'b1, 2'b01, 1'b1, 1'b0);
            wait_clks(50);

            if (WE_RHR !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 7-bit+parity+2stop");
            end
            if (RD[6:0] !== expected_data[6:0]) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch for 7-bit+parity+2stop. Expected 0x%h, got 0x%h", expected_data[6:0], RD[6:0]);
            end
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly for 7-bit+parity+2stop");
            end

            $display("Test %0d PASSED", test_num);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk     = 1'b0;
        Rst     = 1'b1;
        CE_16x  = 1'b0;
        RxD     = 1'b1;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        test_num = 0;

        // Apply reset and verify post-reset state
        apply_reset();
        check_post_reset();

        // Run all tests
        test_sampling_enabled();
        test_sampling_disabled();
        test_terminal_count();
        test_fsm_enabled();
        test_ce16x_pulsing();
        test_multiple_frames();
        test_parity_with_timing();
        test_two_stop_bits();
        test_framing_error();
        test_parity_error();
        test_reset_during_reception();
        test_7bit_parity_2stop();

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end

endmodule
