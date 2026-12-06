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
    // Drives RxD changes on negedge Clk when CE_16x is low to avoid races
    task automatic wait_ce_pulses(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            // Wait for CE_16x to go high, then low
            @(posedge Clk);
            while (!CE_16x) @(posedge Clk);
            // CE_16x is high now, wait for it to go low
            @(negedge Clk); // CE_16x goes low on next posedge, but we sync on negedge
        end
    endtask

    // Task to transmit a single bit (driven on RxD)
    // Drive on negedge Clk when CE_16x is low to ensure stable value
    // before DUT samples on next CE_16x pulse
    task automatic send_bit(input logic bit_val);
        // Wait until CE_16x is low and we are on negedge Clk
        @(negedge Clk);
        while (CE_16x) @(negedge Clk);
        // Drive the new bit value
        RxD <= bit_val;
        // Now wait for 16 full CE_16x cycles
        wait_ce_pulses(16);
    endtask

    // Task to transmit a complete UART frame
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
            ones_count = 0;
            for (j = 0; j < num_data_bits; j++) begin
                if (data_bits[j])
                    ones_count = ones_count + 1;
            end
            case (par)
                2'b00: parity_bit = ~(ones_count[0]); // odd parity
                2'b01: parity_bit = ones_count[0];    // even parity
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

    // Function to compute expected RD[7:0] based on DUT alignment behavior
    // The DUT shifts data into RSR LSB-first. In 7-bit mode, 7 bits are shifted
    // into RSR[6:0] and RSR[7] retains its reset value (0) or gets the last
    // shifted bit. We mask the comparison for 7-bit mode to only check RD[6:0].
    function automatic logic [7:0] mask_expected(
        input logic [7:0] data,
        input logic       len
    );
        if (len == 1'b0)
            mask_expected = data & 8'h7F;  // only lower 7 bits matter
        else
            mask_expected = data;
    endfunction

    // Task to check received data
    task automatic check_received(
        input logic [7:0] expected_data,
        input logic       expected_error,
        input logic       len,
        input string      scenario
    );
        int timeout;
        logic [7:0] expected_masked;
        logic [7:0] received_masked;

        timeout = 0;
        while (!WE_RHR && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Timeout waiting for WE_RHR", scenario);
        end

        // Mask comparison for 7-bit mode
        expected_masked = mask_expected(expected_data, len);
        received_masked = mask_expected(RD[7:0], len);

        if (received_masked !== expected_masked) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Data mismatch. Expected 0x%02h (masked), got 0x%02h (masked), raw RD=0x%02h",
                   scenario, expected_masked, received_masked, RD[7:0]);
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
        send_frame(8'h55, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h55, 1'b0, 1'b0, "length_zero_0x55");

        // Scenario: length_zero with data 0x00
        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, 1'b0, "length_zero_0x00");

        // Scenario: length_zero with data 0x7F (max 7-bit)
        send_frame(8'h7F, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h7F, 1'b0, 1'b0, "length_zero_0x7F");

        // Scenario: length_one (8-bit mode, no parity, 1 stop bit)
        send_frame(8'hAA, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hAA, 1'b0, 1'b1, "length_one_0xAA");

        // Scenario: length_one with data 0x00
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, 1'b1, "length_one_0x00");

        // Scenario: length_one with data 0xFF
        send_frame(8'hFF, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hFF, 1'b0, 1'b1, "length_one_0xFF");

        // Scenario: receive_zero (all zeros)
        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, 1'b1, "receive_zero_8bit");

        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, 1'b0, "receive_zero_7bit");

        // Scenario: receive_one (all ones)
        send_frame(8'hFF, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'hFF, 1'b0, 1'b1, "receive_one_8bit");

        send_frame(8'h7F, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h7F, 1'b0, 1'b0, "receive_one_7bit");

        // Scenario: last_bit_seven (7-bit mode, verify MSB of 7-bit data)
        send_frame(8'h40, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h40, 1'b0, 1'b0, "last_bit_seven_0x40");

        send_frame(8'h00, 1'b0, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, 1'b0, "last_bit_seven_0x00");

        // Scenario: last_bit_eight (8-bit mode, verify MSB of 8-bit data)
        send_frame(8'h80, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h80, 1'b0, 1'b1, "last_bit_eight_0x80");

        send_frame(8'h00, 1'b1, 1'b0, 1'b0, 2'b00);
        check_received(8'h00, 1'b0, 1'b1, "last_bit_eight_0x00");

        // Additional corner: 7-bit mode with parity (odd parity)
        send_frame(8'h55, 1'b0, 1'b0, 1'b1, 2'b00);
        check_received(8'h55, 1'b0, 1'b0, "length_zero_parity_odd_0x55");

        // Additional corner: 8-bit mode with parity (even parity)
        send_frame(8'hAA, 1'b1, 1'b0, 1'b1, 2'b01);
        check_received(8'hAA, 1'b0, 1'b1, "length_one_parity_even_0xAA");

        // Additional corner: 8-bit mode with 2 stop bits
        send_frame(8'h33, 1'b1, 1'b1, 1'b0, 2'b00);
        check_received(8'h33, 1'b0, 1'b1, "length_one_2stop_0x33");

        // Additional corner: 7-bit mode with 2 stop bits
        send_frame(8'h33, 1'b0, 1'b1, 1'b0, 2'b00);
        check_received(8'h33, 1'b0, 1'b0, "length_zero_2stop_0x33");

        // Additional corner: stick parity 0
        send_frame(8'h55, 1'b1, 1'b0, 1'b1, 2'b10);
        check_received(8'h55, 1'b0, 1'b1, "stick_parity_0");

        // Additional corner: stick parity 1
        send_frame(8'h55, 1'b1, 1'b0, 1'b1, 2'b11);
        check_received(8'h55, 1'b0, 1'b1, "stick_parity_1");

        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

endmodule
