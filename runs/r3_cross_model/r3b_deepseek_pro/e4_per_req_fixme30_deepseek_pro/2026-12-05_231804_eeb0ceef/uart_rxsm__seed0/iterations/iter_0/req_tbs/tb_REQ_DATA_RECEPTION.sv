module tb_REQ_DATA_RECEPTION;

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

    // Clock generation: period 10 time units
    always #5 Clk = ~Clk;

    // CE_16x generation: 16x baud rate enable pulse
    // We'll generate a pulse every 16 clock cycles to simulate CE_16x
    reg [3:0] ce_counter;
    always @(posedge Clk or posedge Rst) begin
        if (Rst)
            ce_counter <= 4'd0;
        else
            ce_counter <= ce_counter + 4'd1;
    end
    always @(*) begin
        CE_16x = (ce_counter == 4'd0);
    end

    // Task to apply reset
    task automatic apply_reset();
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

    // Task to wait for a specific number of CE_16x pulses
    task automatic wait_ce_pulses(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            @(posedge Clk);
            while (!CE_16x) @(posedge Clk);
        end
    endtask

    // Task to transmit a single bit (driven on RxD)
    // The bit is sampled by DUT on CE_16x pulses
    task automatic send_bit(input logic bit_val);
        RxD <= bit_val;
        wait_ce_pulses(16);
    endtask

    // Task to transmit a complete UART frame
    // data: 8-bit data value (LSB first)
    // len: 0 for 7-bit, 1 for 8-bit
    // num_stop: 0 for 1 stop bit, 1 for 2 stop bits
    // par_en: parity enable
    // par: parity type
    task automatic send_frame(
        input logic [7:0] data,
        input logic       len,
        input logic       num_stop,
        input logic       par_en,
        input logic [1:0] par
    );
        int i;
        int num_data_bits;
        logic parity_bit;
        logic [7:0] data_bits;
        int ones_count;
        int j;

        // Configure DUT
        Len     <= len;
        NumStop <= num_stop;
        ParEn   <= par_en;
        Par     <= par;

        num_data_bits = (len == 1'b0) ? 7 : 8;
        data_bits = data;

        // Start bit
        send_bit(1'b0);

        // Data bits (LSB first)
        for (i = 0; i < num_data_bits; i++) begin
            send_bit(data_bits[i]);
        end

        // Parity bit if enabled
        if (par_en) begin
            // Count ones in data bits
            ones_count = 0;
            for (j = 0; j < num_data_bits; j++) begin
                if (data_bits[j])
                    ones_count = ones_count + 1;
            end
            case (par)
                2'b00: parity_bit = ~(ones_count[0]); // odd parity: make total ones odd
                2'b01: parity_bit = ones_count[0];    // even parity: make total ones even
                2'b10: parity_bit = 1'b0;             // stick parity 0
                2'b11: parity_bit = 1'b1;             // stick parity 1
                default: parity_bit = 1'b0;
            endcase
            send_bit(parity_bit);
        end

        // Stop bit(s)
        send_bit(1'b1);
        if (num_stop == 1'b1)
            send_bit(1'b1);
    endtask

    // Task to check received data
    task automatic check_received(
        input logic [7:0] expected_data,
        input logic       expected_error,
        input string      scenario
    );
        // Wait for WE_RHR to be asserted
        // Timeout after some cycles
        int timeout;
        timeout = 0;
        while (!WE_RHR && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Timeout waiting for WE_RHR", scenario);
        end

        // Check received data
        if (RD[7:0] !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Data mismatch. Expected 0x%02h, got 0x%02h",
                   scenario, expected_data, RD[7:0]);
        end

        // Check error bit
        if (RD[8] !== expected_error) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Error bit mismatch. Expected %b, got %b",
                   scenario, expected_error, RD[8]);
        end

        // Wait one more cycle to ensure WE_RHR deasserts
        @(posedge Clk);
    endtask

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

        // Verify initial state: RxIdle or RxWait should be asserted
        if (!RxIdle && !RxWait) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] After reset, neither RxIdle nor RxWait asserted");
        end

        // ============================================
        // Test scenarios for REQ_DATA_RECEPTION
        // ============================================

        // Scenario: length_zero (7-bit mode, no parity, 1 stop bit)
        // Test with data 0x55 (alternating bits)
        send_frame(8'h55, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h55, 1'b0, "length_zero_0x55");

        // Scenario: length_zero with data 0x00
        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "length_zero_0x00");

        // Scenario: length_zero with data 0x7F (max 7-bit)
        send_frame(8'h7F, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h7F, 1'b0, "length_zero_0x7F");

        // Scenario: length_one (8-bit mode, no parity, 1 stop bit)
        // Test with data 0xAA
        send_frame(8'hAA, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hAA, 1'b0, "length_one_0xAA");

        // Scenario: length_one with data 0x00
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "length_one_0x00");

        // Scenario: length_one with data 0xFF
        send_frame(8'hFF, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hFF, 1'b0, "length_one_0xFF");

        // Scenario: receive_zero (all zeros)
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "receive_zero_8bit");

        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "receive_zero_7bit");

        // Scenario: receive_one (all ones)
        send_frame(8'hFF, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hFF, 1'b0, "receive_one_8bit");

        send_frame(8'h7F, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h7F, 1'b0, "receive_one_7bit");

        // Scenario: last_bit_seven (7-bit mode, verify MSB of 7-bit data)
        // Send 0x40 (bit 6 set, bits 5:0 clear)
        send_frame(8'h40, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h40, 1'b0, "last_bit_seven_0x40");

        // Send 0x00 with 7-bit mode (bit 6 clear)
        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "last_bit_seven_0x00");

        // Scenario: last_bit_eight (8-bit mode, verify MSB of 8-bit data)
        // Send 0x80 (bit 7 set, bits 6:0 clear)
        send_frame(8'h80, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h80, 1'b0, "last_bit_eight_0x80");

        // Send 0x00 with 8-bit mode (bit 7 clear)
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, "last_bit_eight_0x00");

        // Additional corner: 7-bit mode with parity (odd parity)
        // Data 0x55 has 4 ones -> odd parity bit = 1 (to make 5 ones total)
        send_frame(8'h55, 1'b0, 1'b0, 1'b1, 2'b00);
        check_received(8'h55, 1'b0, "length_zero_parity_odd_0x55");

        // Additional corner: 8-bit mode with parity (even parity)
        // Data 0xAA has 4 ones -> even parity bit = 0 (to keep 4 ones total)
        send_frame(8'hAA, 1'b1, 1'b0, 1'b1, 2'b01);
        check_received(8'hAA, 1'b0, "length_one_parity_even_0xAA");

        // Additional corner: 8-bit mode with 2 stop bits
        send_frame(8'h33, 1'b1, 1'b1, 1'b0, 2'b00);
        check_received(8'h33, 1'b0, "length_one_2stop_0x33");

        // Additional corner: 7-bit mode with 2 stop bits
        send_frame(8'h33, 1'b0, 1'b1, 1'b0, 2'b00);
        check_received(8'h33, 1'b0, "length_zero_2stop_0x33");

        // Additional corner: stick parity 0
        send_frame(8'h55, 1'b1, 1'b0, 1'b1, 2'b10);
        check_received(8'h55, 1'b0, "stick_parity_0");

        // Additional corner: stick parity 1
        send_frame(8'h55, 1'b1, 1'b0, 1'b1, 2'b11);
        check_received(8'h55, 1'b0, "stick_parity_1");

        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

endmodule
