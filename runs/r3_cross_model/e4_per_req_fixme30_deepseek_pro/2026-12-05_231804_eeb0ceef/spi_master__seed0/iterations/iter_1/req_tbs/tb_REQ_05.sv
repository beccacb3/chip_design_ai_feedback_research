`timescale 1ns / 1ps

module tb_REQ_05;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to perform a reset
    task automatic do_reset;
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b0;
        res_senderr <= 1'b0;
        miso <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to the DUT buffer
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to check that the DUT transitions to busy and captures configuration
    task automatic check_transition_and_first_bit(
        input logic [2:0] presc_val,
        input logic lsb_val,
        input logic [1:0] mode_val,
        input logic [WORD_LEN-1:0] tx_data,
        input logic expected_first_mosi
    );
        logic expected_cpol;
        logic expected_cpha;
        logic first_bit_from_data;

        // Set configuration
        prescaller <= presc_val;
        lsbfirst <= lsb_val;
        mode <= mode_val;

        // Ensure DUT is idle
        @(posedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_05] Buffer should be empty before test start");
        end
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_05] SS should be high (inactive) when idle");
        end

        // Write data to trigger transition
        write_data(tx_data);

        // After write, the DUT should transition to busy on the next posedge
        @(negedge clk);
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_05] SS should be asserted (low) when busy");
        end

        // Determine expected first MOSI bit based on mode and bit order
        expected_cpol = mode_val[1];
        expected_cpha = mode_val[0];

        if (lsb_val)
            first_bit_from_data = tx_data[0];
        else
            first_bit_from_data = tx_data[WORD_LEN-1];

        // Check MOSI behavior based on CPHA
        if (expected_cpha == 1'b0) begin
            // For CPHA=0, MOSI should be the first bit immediately
            if (mosi !== expected_first_mosi) begin
                $fatal(1, "FAIL: [REQ_05] First MOSI bit incorrect for mode=%b, lsbfirst=%b. Expected %b, got %b",
                       mode_val, lsb_val, expected_first_mosi, mosi);
            end
        end else begin
            // For CPHA=1, verify MOSI is a valid logic level
            if (mosi !== 1'b0 && mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_05] MOSI is not a valid logic level after transition to busy");
            end
        end

        $display("INFO: [REQ_05] Transition to busy verified for mode=%b, lsbfirst=%b, prescaler=%d",
                 mode_val, lsb_val, presc_val);

        // Return to idle by resetting
        do_reset;
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b0;
        res_senderr = 1'b0;
        miso = 1'b0;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        $display("INFO: [REQ_05] Starting tests for idle_with_data transitions");

        // Test data patterns
        logic [WORD_LEN-1:0] test_data;
        test_data = 8'b10110010;

        // Test all combinations of mode and lsbfirst
        // mode_0_msb_first
        $display("INFO: [REQ_05] Testing mode=0 (CPOL=0, CPHA=0), MSB first");
        check_transition_and_first_bit(3'd1, 1'b0, 2'b00, test_data, test_data[WORD_LEN-1]);

        // mode_0_lsb_first
        $display("INFO: [REQ_05] Testing mode=0 (CPOL=0, CPHA=0), LSB first");
        check_transition_and_first_bit(3'd1, 1'b1, 2'b00, test_data, test_data[0]);

        // mode_1_msb_first (CPOL=0, CPHA=1)
        $display("INFO: [REQ_05] Testing mode=1 (CPOL=0, CPHA=1), MSB first");
        check_transition_and_first_bit(3'd1, 1'b0, 2'b01, test_data, test_data[WORD_LEN-1]);

        // mode_1_lsb_first
        $display("INFO: [REQ_05] Testing mode=1 (CPOL=0, CPHA=1), LSB first");
        check_transition_and_first_bit(3'd1, 1'b1, 2'b01, test_data, test_data[0]);

        // mode_2_msb_first (CPOL=1, CPHA=0)
        $display("INFO: [REQ_05] Testing mode=2 (CPOL=1, CPHA=0), MSB first");
        check_transition_and_first_bit(3'd1, 1'b0, 2'b10, test_data, test_data[WORD_LEN-1]);

        // mode_2_lsb_first
        $display("INFO: [REQ_05] Testing mode=2 (CPOL=1, CPHA=0), LSB first");
        check_transition_and_first_bit(3'd1, 1'b1, 2'b10, test_data, test_data[0]);

        // mode_3_msb_first (CPOL=1, CPHA=1)
        $display("INFO: [REQ_05] Testing mode=3 (CPOL=1, CPHA=1), MSB first");
        check_transition_and_first_bit(3'd1, 1'b0, 2'b11, test_data, test_data[WORD_LEN-1]);

        // mode_3_lsb_first
        $display("INFO: [REQ_05] Testing mode=3 (CPOL=1, CPHA=1), LSB first");
        check_transition_and_first_bit(3'd1, 1'b1, 2'b11, test_data, test_data[0]);

        // Additional corner case: idle_with_data with different prescaler values
        $display("INFO: [REQ_05] Testing different prescaler values");
        check_transition_and_first_bit(3'd0, 1'b0, 2'b00, 8'hFF, 1'b1);
        check_transition_and_first_bit(3'd7, 1'b1, 2'b11, 8'h00, 1'b0);

        // Test with all zeros and all ones data
        $display("INFO: [REQ_05] Testing with all-zeros data");
        check_transition_and_first_bit(3'd2, 1'b0, 2'b01, 8'h00, 1'b0);
        check_transition_and_first_bit(3'd2, 1'b1, 2'b01, 8'h00, 1'b0);

        $display("INFO: [REQ_05] Testing with all-ones data");
        check_transition_and_first_bit(3'd3, 1'b0, 2'b10, 8'hFF, 1'b1);
        check_transition_and_first_bit(3'd3, 1'b1, 2'b10, 8'hFF, 1'b1);

        $display("PASS: [REQ_05]");
        $finish;
    end

endmodule
