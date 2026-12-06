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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate a pulse every 16 clock cycles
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

    // Task to wait for N CE_16x pulses
    task wait_ce_pulses(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
                while (!CE_16x) @(posedge Clk);
            end
        end
    endtask

    // Task to apply reset
    task apply_reset;
        begin
            Rst <= 1'b1;
            RxD <= 1'b1; // idle line
            Len <= 1'b0;
            NumStop <= 1'b0;
            ParEn <= 1'b0;
            Par <= 2'b00;
            repeat(5) @(posedge Clk);
            Rst <= 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to send a complete UART frame and return the captured RD and WE_RHR
    // data_bits: 7 or 8 bits of data (LSB first)
    // parity_en: 1 to include parity bit
    // parity_type: 00=odd, 01=even, 10/11=stick parity (stick 0 for 10, stick 1 for 11)
    // num_stop: 0 for 1 stop bit, 1 for 2 stop bits
    // Returns: captured RD value, WE_RHR pulse seen
    task send_frame(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       num_stop,
        input       len_8bits,  // 0=7 bits, 1=8 bits
        output reg [8:0] captured_rd,
        output reg       we_seen
    );
        reg [7:0] frame_data;
        reg       parity_bit;
        reg [3:0] bit_count;
        reg [7:0] data_to_send;
        integer   i;
        begin
            // Configure DUT
            Len <= len_8bits;
            ParEn <= parity_en;
            Par <= parity_type;
            NumStop <= num_stop;

            // Wait for idle state
            @(posedge Clk);
            while (!RxIdle) @(posedge Clk);

            // Send start bit (low)
            RxD <= 1'b0;
            wait_ce_pulses(1); // hold start bit for one baud period

            // Determine number of data bits
            bit_count = len_8bits ? 4'd8 : 4'd7;
            data_to_send = data_bits;

            // Send data bits LSB first
            for (i = 0; i < bit_count; i = i + 1) begin
                RxD <= data_to_send[0];
                data_to_send = data_to_send >> 1;
                wait_ce_pulses(1);
            end

            // Calculate and send parity bit if enabled
            if (parity_en) begin
                parity_bit = 1'b0;
                case (parity_type)
                    2'b00: begin // odd parity
                        parity_bit = ~(^data_bits[bit_count-1:0]);
                    end
                    2'b01: begin // even parity
                        parity_bit = ^data_bits[bit_count-1:0];
                    end
                    2'b10: begin // stick parity 0
                        parity_bit = 1'b0;
                    end
                    2'b11: begin // stick parity 1
                        parity_bit = 1'b1;
                    end
                endcase
                RxD <= parity_bit;
                wait_ce_pulses(1);
            end

            // Send stop bit(s)
            RxD <= 1'b1;
            wait_ce_pulses(1);
            if (num_stop) begin
                wait_ce_pulses(1);
            end

            // Return to idle
            RxD <= 1'b1;

            // Wait for WE_RHR pulse
            we_seen = 1'b0;
            captured_rd = 9'b0;
            // Wait up to 5 baud periods for WE_RHR
            for (i = 0; i < 5; i = i + 1) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    captured_rd = RD;
                    we_seen = 1'b1;
                    // Wait one more cycle to ensure WE_RHR is captured
                    @(posedge Clk);
                    break;
                end
            end
        end
    endtask

    // Task to send a frame with error (bad stop bit or parity error)
    task send_frame_with_error(
        input [7:0] data_bits,
        input       parity_en,
        input [1:0] parity_type,
        input       num_stop,
        input       len_8bits,
        input       inject_parity_error, // 1 to flip parity bit
        input       inject_frame_error,  // 1 to send bad stop bit
        output reg [8:0] captured_rd,
        output reg       we_seen
    );
        reg [7:0] data_to_send;
        reg       parity_bit;
        reg [3:0] bit_count;
        integer   i;
        begin
            Len <= len_8bits;
            ParEn <= parity_en;
            Par <= parity_type;
            NumStop <= num_stop;

            @(posedge Clk);
            while (!RxIdle) @(posedge Clk);

            // Start bit
            RxD <= 1'b0;
            wait_ce_pulses(1);

            bit_count = len_8bits ? 4'd8 : 4'd7;
            data_to_send = data_bits;

            // Data bits
            for (i = 0; i < bit_count; i = i + 1) begin
                RxD <= data_to_send[0];
                data_to_send = data_to_send >> 1;
                wait_ce_pulses(1);
            end

            // Parity bit
            if (parity_en) begin
                parity_bit = 1'b0;
                case (parity_type)
                    2'b00: parity_bit = ~(^data_bits[bit_count-1:0]);
                    2'b01: parity_bit = ^data_bits[bit_count-1:0];
                    2'b10: parity_bit = 1'b0;
                    2'b11: parity_bit = 1'b1;
                endcase
                if (inject_parity_error)
                    parity_bit = ~parity_bit;
                RxD <= parity_bit;
                wait_ce_pulses(1);
            end

            // Stop bit(s)
            if (inject_frame_error)
                RxD <= 1'b0; // bad stop bit
            else
                RxD <= 1'b1;
            wait_ce_pulses(1);
            if (num_stop) begin
                if (inject_frame_error)
                    RxD <= 1'b0;
                else
                    RxD <= 1'b1;
                wait_ce_pulses(1);
            end

            RxD <= 1'b1;

            // Wait for WE_RHR
            we_seen = 1'b0;
            captured_rd = 9'b0;
            for (i = 0; i < 5; i = i + 1) begin
                @(posedge Clk);
                if (WE_RHR) begin
                    captured_rd = RD;
                    we_seen = 1'b1;
                    @(posedge Clk);
                    break;
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        reg [8:0] rd_val;
        reg       we_val;
        reg [7:0] test_data;

        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;
        ce_counter = 4'd0;
        CE_16x = 1'b0;

        // Apply reset
        apply_reset;

        // Wait for idle
        @(posedge Clk);
        while (!RxIdle) @(posedge Clk);

        $display("=== Test 1: output_enabled - 8-bit data, no parity, 1 stop bit ===");
        test_data = 8'hA5;
        send_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test1: WE_RHR not asserted for valid frame");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test1: RD data mismatch. Expected 0x%h, got 0x%h", test_data, rd_val[7:0]);
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test1: Error bit should be 0 for valid frame");
        $display("PASS: Test1 - 8-bit data, no parity, 1 stop bit");

        $display("=== Test 2: output_enabled - 7-bit data, no parity, 1 stop bit ===");
        test_data = 8'h55; // only lower 7 bits matter
        send_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b0, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test2: WE_RHR not asserted for 7-bit frame");
        if (rd_val[6:0] !== test_data[6:0])
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test2: RD data mismatch. Expected 0x%h, got 0x%h", test_data[6:0], rd_val[6:0]);
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test2: Error bit should be 0");
        $display("PASS: Test2 - 7-bit data, no parity, 1 stop bit");

        $display("=== Test 3: output_enabled - 8-bit data, even parity, 1 stop bit ===");
        test_data = 8'h33; // even parity: number of 1s = 4 (even), parity bit = 0
        send_frame(test_data, 1'b1, 2'b01, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test3: WE_RHR not asserted with even parity");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test3: RD data mismatch. Expected 0x%h, got 0x%h", test_data, rd_val[7:0]);
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test3: Error bit should be 0 with correct parity");
        $display("PASS: Test3 - 8-bit data, even parity, 1 stop bit");

        $display("=== Test 4: output_enabled - 8-bit data, odd parity, 2 stop bits ===");
        test_data = 8'h0F; // odd parity: number of 1s = 4 (even), parity bit = 1 to make odd
        send_frame(test_data, 1'b1, 2'b00, 1'b1, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test4: WE_RHR not asserted with odd parity and 2 stop bits");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test4: RD data mismatch. Expected 0x%h, got 0x%h", test_data, rd_val[7:0]);
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test4: Error bit should be 0");
        $display("PASS: Test4 - 8-bit data, odd parity, 2 stop bits");

        $display("=== Test 5: output_enabled - stick parity 0 ===");
        test_data = 8'hFF;
        send_frame(test_data, 1'b1, 2'b10, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test5: WE_RHR not asserted with stick parity 0");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test5: RD data mismatch");
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test5: Error bit should be 0");
        $display("PASS: Test5 - stick parity 0");

        $display("=== Test 6: output_enabled - stick parity 1 ===");
        test_data = 8'h00;
        send_frame(test_data, 1'b1, 2'b11, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test6: WE_RHR not asserted with stick parity 1");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test6: RD data mismatch");
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test6: Error bit should be 0");
        $display("PASS: Test6 - stick parity 1");

        $display("=== Test 7: valid_output_zero - all zero data ===");
        test_data = 8'h00;
        send_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test7: WE_RHR not asserted for zero data");
        if (rd_val[7:0] !== 8'h00)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test7: RD should be 0x00, got 0x%h", rd_val[7:0]);
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test7: Error bit should be 0");
        $display("PASS: Test7 - all zero data");

        $display("=== Test 8: valid_output_nonzero - all ones data ===");
        test_data = 8'hFF;
        send_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test8: WE_RHR not asserted for all ones data");
        if (rd_val[7:0] !== 8'hFF)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test8: RD should be 0xFF, got 0x%h", rd_val[7:0]);
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test8: Error bit should be 0");
        $display("PASS: Test8 - all ones data");

        $display("=== Test 9: error_output_enabled - parity error ===");
        test_data = 8'h55;
        send_frame_with_error(test_data, 1'b1, 2'b01, 1'b0, 1'b1, 1'b1, 1'b0, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test9: WE_RHR should be asserted even with parity error");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test9: RD data mismatch on parity error");
        if (rd_val[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test9: Error bit should be 1 for parity error");
        $display("PASS: Test9 - parity error detected");

        $display("=== Test 10: error_output_enabled - frame error (bad stop bit) ===");
        test_data = 8'hAA;
        send_frame_with_error(test_data, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test10: WE_RHR should be asserted even with frame error");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test10: RD data mismatch on frame error");
        if (rd_val[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test10: Error bit should be 1 for frame error");
        $display("PASS: Test10 - frame error detected");

        $display("=== Test 11: error_output_enabled - both parity and frame error ===");
        test_data = 8'h12;
        send_frame_with_error(test_data, 1'b1, 2'b00, 1'b0, 1'b1, 1'b1, 1'b1, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test11: WE_RHR should be asserted with both errors");
        if (rd_val[7:0] !== test_data)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test11: RD data mismatch with both errors");
        if (rd_val[8] !== 1'b1)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test11: Error bit should be 1 with both errors");
        $display("PASS: Test11 - both parity and frame error");

        $display("=== Test 12: output_disabled - no WE_RHR when no frame sent ===");
        // After reset and idle, WE_RHR should be low
        @(posedge Clk);
        if (WE_RHR !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test12: WE_RHR should be 0 when no frame is being received");
        $display("PASS: Test12 - WE_RHR low in idle");

        $display("=== Test 13: consecutive frames ===");
        // Send two frames back-to-back
        test_data = 8'hC3;
        send_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val || rd_val[7:0] !== test_data || rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test13: First consecutive frame failed");
        test_data = 8'h3C;
        send_frame(test_data, 1'b0, 2'b00, 1'b0, 1'b1, rd_val, we_val);
        if (!we_val || rd_val[7:0] !== test_data || rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test13: Second consecutive frame failed");
        $display("PASS: Test13 - consecutive frames");

        $display("=== Test 14: 7-bit with parity and 2 stop bits ===");
        test_data = 8'h7B; // 7 bits: 0x7B & 0x7F = 0x7B (123)
        send_frame(test_data, 1'b1, 2'b01, 1'b1, 1'b0, rd_val, we_val);
        if (!we_val)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test14: WE_RHR not asserted for 7-bit+parity+2stop");
        if (rd_val[6:0] !== test_data[6:0])
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test14: RD data mismatch for 7-bit frame");
        if (rd_val[8] !== 1'b0)
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test14: Error bit should be 0");
        $display("PASS: Test14 - 7-bit with parity and 2 stop bits");

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end

endmodule
