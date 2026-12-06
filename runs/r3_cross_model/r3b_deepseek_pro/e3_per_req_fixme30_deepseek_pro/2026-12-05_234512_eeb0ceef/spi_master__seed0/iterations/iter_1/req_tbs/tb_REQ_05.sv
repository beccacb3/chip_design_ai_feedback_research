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

    // Track charreceived toggles
    logic prev_charreceived;
    logic charreceived_toggled;

    // Task to perform a reset
    task automatic do_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        prescaller <= 3'b000;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        res_senderr <= 1'b0;
        miso <= 1'b1;
        prev_charreceived <= 1'b0;
        charreceived_toggled <= 1'b0;
        repeat(3) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to configure SPI parameters
    task automatic configure_spi(
        input [2:0] presc,
        input lsb,
        input [1:0] spi_mode
    );
        prescaller <= presc;
        lsbfirst <= lsb;
        mode <= spi_mode;
    endtask

    // Task to wait for transaction completion or timeout
    task automatic wait_for_transaction_complete();
        integer timeout;
        timeout = 0;
        charreceived_toggled = 1'b0;
        prev_charreceived = charreceived;
        
        // Wait for charreceived to toggle or timeout after 10000 cycles
        while (timeout < 10000) begin
            @(posedge clk);
            if (charreceived !== prev_charreceived) begin
                charreceived_toggled = 1'b1;
                prev_charreceived = charreceived;
                break;
            end
            timeout = timeout + 1;
        end
        
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_05] Timeout waiting for transaction to complete");
        end
        
        // Wait for DUT to return to idle
        timeout = 0;
        while (dut.state !== 1'b0 && timeout < 10000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_05] Timeout waiting for DUT to return to idle state");
        end
    endtask

    // Task to check that DUT transitions to busy and asserts SS
    task automatic check_busy_and_ss();
        // Wait a couple of clock cycles for state transition
        @(posedge clk);
        @(posedge clk);
        if (dut.state !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_05] DUT did not transition to busy state");
        end
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_05] Slave select (ss) not asserted (low) when busy");
        end
    endtask

    // Task to check first MOSI bit based on mode and bit order
    task automatic check_first_mosi_bit(
        input [WORD_LEN-1:0] sent_data,
        input lsb,
        input [1:0] spi_mode
    );
        logic expected_mosi;
        // Determine expected first MOSI bit
        if (lsb) begin
            expected_mosi = sent_data[0];
        end else begin
            expected_mosi = sent_data[WORD_LEN-1];
        end

        // Wait for SS assertion and check MOSI
        @(negedge ss);
        // Small delay to allow MOSI to settle
        #1;
        if (mosi !== expected_mosi) begin
            $fatal(1, "FAIL: [REQ_05] First MOSI bit mismatch. Expected %b, got %b (lsb=%b, mode=%b)",
                   expected_mosi, mosi, lsb, spi_mode);
        end
    endtask

    // Task to verify prescaler, bit order, and mode are captured
    task automatic check_captured_config(
        input [2:0] expected_presc,
        input expected_lsb,
        input [1:0] expected_mode
    );
        // Check internal signals of DUT
        if (dut.prescallerbuff !== expected_presc) begin
            $fatal(1, "FAIL: [REQ_05] Prescaler not captured correctly. Expected %0d, got %0d",
                   expected_presc, dut.prescallerbuff);
        end
        if (dut.lsbfirstint !== expected_lsb) begin
            $fatal(1, "FAIL: [REQ_05] LSB first not captured correctly. Expected %b, got %b",
                   expected_lsb, dut.lsbfirstint);
        end
        if (dut.modeint !== expected_mode) begin
            $fatal(1, "FAIL: [REQ_05] Mode not captured correctly. Expected %b, got %b",
                   expected_mode, dut.modeint);
        end
    endtask

    // Task to verify shift register is loaded with input buffer data
    task automatic check_shift_reg_loaded(
        input [WORD_LEN-1:0] expected_data
    );
        if (dut.shift_reg_out !== expected_data) begin
            $fatal(1, "FAIL: [REQ_05] Shift register not loaded with input buffer data. Expected %h, got %h",
                   expected_data, dut.shift_reg_out);
        end
    endtask

    // Test scenario runner
    task automatic test_scenario(
        input string scenario_name,
        input [WORD_LEN-1:0] test_data,
        input [2:0] presc,
        input lsb,
        input [1:0] spi_mode
    );
        $display("Running scenario: %s", scenario_name);

        // Reset DUT
        do_reset();

        // Verify idle state
        if (dut.state !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_05] DUT not in idle state after reset");
        end

        // Configure SPI parameters
        configure_spi(presc, lsb, spi_mode);

        // Write data to trigger transmission
        write_data(test_data);

        // Check that DUT transitions to busy and asserts SS
        check_busy_and_ss();

        // Check that prescaler, bit order, and mode are captured
        check_captured_config(presc, lsb, spi_mode);

        // Check that shift register is loaded with input buffer data
        check_shift_reg_loaded(test_data);

        // Check first MOSI bit
        check_first_mosi_bit(test_data, lsb, spi_mode);

        // Wait for transaction to complete before next scenario
        wait_for_transaction_complete();

        $display("Scenario %s PASSED", scenario_name);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        miso = 1'b1;
        prev_charreceived = 1'b0;
        charreceived_toggled = 1'b0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        // Test all scenarios
        // Scenario: idle_with_data (mode 0, MSB first)
        test_scenario("idle_with_data_mode0_msb", 8'hA5, 3'b001, 1'b0, 2'b00);

        // Scenario: mode_0_msb_first
        test_scenario("mode_0_msb_first", 8'h5A, 3'b010, 1'b0, 2'b00);

        // Scenario: mode_0_lsb_first
        test_scenario("mode_0_lsb_first", 8'h3C, 3'b011, 1'b1, 2'b00);

        // Scenario: mode_1_msb_first
        test_scenario("mode_1_msb_first", 8'hC3, 3'b100, 1'b0, 2'b01);

        // Scenario: mode_1_lsb_first
        test_scenario("mode_1_lsb_first", 8'h99, 3'b101, 1'b1, 2'b01);

        // Scenario: mode_2_msb_first
        test_scenario("mode_2_msb_first", 8'h66, 3'b110, 1'b0, 2'b10);

        // Scenario: mode_2_lsb_first
        test_scenario("mode_2_lsb_first", 8'h18, 3'b111, 1'b1, 2'b10);

        // Scenario: mode_3_msb_first
        test_scenario("mode_3_msb_first", 8'h81, 3'b001, 1'b0, 2'b11);

        // Scenario: mode_3_lsb_first
        test_scenario("mode_3_lsb_first", 8'h7E, 3'b010, 1'b1, 2'b11);

        // All tests passed
        $display("PASS: [REQ_05]");
        $finish;
    end

endmodule
