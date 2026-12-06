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

    // CE_16x generation: pulse every 16 clock cycles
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
                ce_counter <= ce_counter + 1;
                CE_16x     <= 1'b0;
            end
        end
    end

    // Task to apply reset and configure DUT
    task automatic apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to wait for a specific number of CE_16x pulses
    task automatic wait_ce_pulses(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            @(posedge Clk);
            while (CE_16x !== 1'b1) @(posedge Clk);
        end
    endtask

    // Task to transmit a complete UART frame
    // data_bits: 8-bit data (only lower data_len bits used)
    // parity_bit: parity bit value (ignored if ParEn=0)
    // stop_bits: number of stop bits (1 or 2)
    // data_len: 7 or 8
    task automatic transmit_frame(
        input logic [7:0] data_bits,
        input logic       parity_bit,
        input int         stop_bits,
        input int         data_len
    );
        int i;
        // Start bit
        RxD <= 1'b0;
        wait_ce_pulses(16);

        // Data bits (LSB first)
        for (i = 0; i < data_len; i++) begin
            RxD <= data_bits[i];
            wait_ce_pulses(16);
        end

        // Parity bit if enabled
        if (ParEn) begin
            RxD <= parity_bit;
            wait_ce_pulses(16);
        end

        // Stop bits
        RxD <= 1'b1;
        wait_ce_pulses(16);
        if (stop_bits == 2) begin
            wait_ce_pulses(16);
        end
    endtask

    // Task to verify received data
    // For 7-bit mode, only RD[6:0] is checked; RD[7] is ignored (residual from RSR)
    // For 8-bit mode, all RD[7:0] is checked
    // RD[8] is the error bit
    task automatic check_received_data(
        input logic [7:0] expected_data,
        input int         data_len,
        input logic       expect_error
    );
        logic [8:0] expected_rd;
        logic [7:0] mask;

        if (data_len == 7) begin
            mask = 8'h7F;
        end else begin
            mask = 8'hFF;
        end

        // Check error bit
        if (RD[8] !== expect_error) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error bit mismatch. Expected: %b, Got: %b",
                   expect_error, RD[8]);
        end

        // Check data bits (masked for 7-bit mode)
        if ((RD[7:0] & mask) !== (expected_data & mask)) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] RD data mismatch. Expected: %b, Got: %b (masked: %b)",
                   expected_data & mask, RD[7:0] & mask, mask);
        end

        if (WE_RHR !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_RECEPTION] WE_RHR not asserted when data ready");
        end
    endtask

    // Test scenario: length_zero (7-bit mode, no parity, 1 stop bit)
    task automatic test_length_zero();
        logic [7:0] test_data;
        $display("Running test_length_zero (7-bit mode, no parity, 1 stop bit)");
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);

        // Test with data 0x55 (7-bit: 1010101)
        test_data = 8'h55;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 7, 1'b0);
        $display("  test_length_zero: data 0x55 passed");

        // Test with data 0x00
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h00;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 7, 1'b0);
        $display("  test_length_zero: data 0x00 passed");

        // Test with data 0x7F (all ones in 7-bit)
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h7F;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 7, 1'b0);
        $display("  test_length_zero: data 0x7F passed");
    endtask

    // Test scenario: length_one (8-bit mode, no parity, 1 stop bit)
    task automatic test_length_one();
        logic [7:0] test_data;
        $display("Running test_length_one (8-bit mode, no parity, 1 stop bit)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);

        // Test with data 0xAA
        test_data = 8'hAA;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_length_one: data 0xAA passed");

        // Test with data 0x00
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h00;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_length_one: data 0x00 passed");

        // Test with data 0xFF
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'hFF;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_length_one: data 0xFF passed");
    endtask

    // Test scenario: receive_zero (all zeros, 8-bit)
    task automatic test_receive_zero();
        logic [7:0] test_data;
        $display("Running test_receive_zero (all zeros, 8-bit, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h00;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_receive_zero passed");
    endtask

    // Test scenario: receive_one (all ones, 8-bit)
    task automatic test_receive_one();
        logic [7:0] test_data;
        $display("Running test_receive_one (all ones, 8-bit, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'hFF;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_receive_one passed");
    endtask

    // Test scenario: last_bit_seven (7-bit mode, MSB=1)
    task automatic test_last_bit_seven();
        logic [7:0] test_data;
        $display("Running test_last_bit_seven (7-bit, MSB=1, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        // Data with bit 6 set (7-bit MSB)
        test_data = 8'h40;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 7, 1'b0);
        $display("  test_last_bit_seven: data 0x40 passed");

        // Test with 0x7F (all 7 bits set)
        apply_reset();
        Len     <= 1'b0;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'h7F;
        transmit_frame(test_data, 1'b0, 1, 7);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 7, 1'b0);
        $display("  test_last_bit_seven: data 0x7F passed");
    endtask

    // Test scenario: last_bit_eight (8-bit mode, MSB=1)
    task automatic test_last_bit_eight();
        logic [7:0] test_data;
        $display("Running test_last_bit_eight (8-bit, MSB=1, no parity, 1 stop)");
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        // Data with bit 7 set (8-bit MSB)
        test_data = 8'h80;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_last_bit_eight: data 0x80 passed");

        // Test with 0xFF
        apply_reset();
        Len     <= 1'b1;
        NumStop <= 1'b0;
        ParEn   <= 1'b0;
        Par     <= 2'b00;
        RxD     <= 1'b1;
        wait_ce_pulses(5);
        test_data = 8'hFF;
        transmit_frame(test_data, 1'b0, 1, 8);
        @(posedge Clk);
        while (WE_RHR !== 1'b1) @(posedge Clk);
        check_received_data(test_data, 8, 1'b0);
        $display("  test_last_bit_eight: data 0xFF passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Rst     = 1'b0;
        CE_16x  = 1'b0;
        Len     = 1'b0;
        NumStop = 1'b0;
        ParEn   = 1'b0;
        Par     = 2'b00;
        RxD     = 1'b1;
        ce_counter = 4'd0;

        // Apply reset at start
        Rst = 1'b1;
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        // Run all test scenarios
        test_length_zero();
        test_length_one();
        test_receive_zero();
        test_receive_one();
        test_last_bit_seven();
        test_last_bit_eight();

        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end

endmodule
