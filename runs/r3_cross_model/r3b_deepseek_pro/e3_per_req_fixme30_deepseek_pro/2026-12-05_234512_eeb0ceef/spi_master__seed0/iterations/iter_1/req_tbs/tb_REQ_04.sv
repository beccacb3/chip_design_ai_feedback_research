// Testbench for REQ_04: Prescaler demultiplexer mapping verification
// Tests all 8 prescaler values (0-7) and their corresponding terminal counts
// Terminal counts: 1, 3, 7, 15, 31, 63, 127, 255

module tb_REQ_04;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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

    // Bidirectional data bus control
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

    // Clock generation: 100MHz (10ns period)
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // Expected terminal counts for prescaler values 0-7
    // Using individual localparams to avoid Icarus array initialization issues
    localparam [7:0] TC_PRESC_0 = 8'd1;
    localparam [7:0] TC_PRESC_1 = 8'd3;
    localparam [7:0] TC_PRESC_2 = 8'd7;
    localparam [7:0] TC_PRESC_3 = 8'd15;
    localparam [7:0] TC_PRESC_4 = 8'd31;
    localparam [7:0] TC_PRESC_5 = 8'd63;
    localparam [7:0] TC_PRESC_6 = 8'd127;
    localparam [7:0] TC_PRESC_7 = 8'd255;

    // Function to get expected terminal count for a given prescaler
    function automatic [7:0] get_terminal_count(input [2:0] presc);
        case (presc)
            3'd0:    get_terminal_count = TC_PRESC_0;
            3'd1:    get_terminal_count = TC_PRESC_1;
            3'd2:    get_terminal_count = TC_PRESC_2;
            3'd3:    get_terminal_count = TC_PRESC_3;
            3'd4:    get_terminal_count = TC_PRESC_4;
            3'd5:    get_terminal_count = TC_PRESC_5;
            3'd6:    get_terminal_count = TC_PRESC_6;
            3'd7:    get_terminal_count = TC_PRESC_7;
            default: get_terminal_count = 8'd1;
        endcase
    endfunction

    // Task to reset the DUT
    task automatic reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 0;
        lsbfirst = 0;
        mode = 0;
        miso = 0;
        res_senderr = 0;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedge clk);
        @(negedge clk);
        data_oe = 1;
        data_drive = value;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedg clk);
    endtask

    // Task to wait for transaction completion
    task automatic wait_for_completion;
        logic prev_charreceived;
        prev_charreceived = charreceived;
        while (charreceived == prev_charreceived) @(posedge clk);
    endtask

    // Task to measure SCK period for a given prescaler
    // Measures multiple SCK cycles and averages to get reliable period
    task automatic measure_sck_period(
        input [2:0] presc_value,
        output int measured_half_period,
        output int measured_full_period
    );
        logic prev_sck;
        int sck_high_time;
        int sck_low_time;
        int half_period_sum;
        int full_period_sum;
        int num_measurements;
        int i;
        int edge_count;

        // Set prescaler and start a transaction
        prescaller = presc_value;
        write_data(8'hA5);  // Write arbitrary data to start transaction

        // Wait for SS to go low (transaction start)
        while (ss) @(posedge clk);

        // Wait for SCK to stabilize and skip first partial edge
        // Wait until we see at least 2 SCK edges before measuring
        prev_sck = sck;
        edge_count = 0;
        while (edge_count < 2) begin
            @(posedge clk);
            if (sck != prev_sck) begin
                edge_count = edge_count + 1;
                prev_sck = sck;
            end
        end

        // Now measure multiple SCK half-periods
        half_period_sum = 0;
        full_period_sum = 0;
        num_measurements = 0;

        // Measure up to 4 full SCK cycles
        for (i = 0; i < 4; i = i + 1) begin
            // Measure high time
            sck_high_time = 0;
            prev_sck = sck;
            while (sck == prev_sck) begin
                @(posedge clk);
                sck_high_time = sck_high_time + 1;
            end

            // Measure low time
            sck_low_time = 0;
            prev_sck = sck;
            while (sck == prev_sck) begin
                @(posedge clk);
                sck_low_time = sck_low_time + 1;
            end

            half_period_sum = half_period_sum + sck_high_time;
            full_period_sum = full_period_sum + sck_high_time + sck_low_time;
            num_measurements = num_measurements + 1;
        end

        // Calculate average half-period and full-period
        measured_half_period = half_period_sum / num_measurements;
        measured_full_period = full_period_sum / num_measurements;

        // Wait for transaction to complete
        wait_for_completion();
    endtask

    // Task to verify prescaler mapping by counting SCK edges
    task automatic verify_prescaler_mapping(
        input [2:0] presc_value,
        input [7:0] expected_term_count
    );
        int measured_half_period;
        int measured_full_period;
        int expected_clk_count;
        int tolerance;

        // Expected number of clk cycles per SCK half-period
        // The counter counts from 0 to terminal_count, so it takes (terminal_count+1) clk cycles
        // to toggle SCK (one half period)
        expected_clk_count = expected_term_count + 1;

        // Measure actual SCK period
        measure_sck_period(presc_value, measured_half_period, measured_full_period);

        // Allow tolerance of +/-1 clk cycle due to measurement alignment
        tolerance = 1;

        // Check that measured half-period matches expected
        if (measured_half_period < (expected_clk_count - tolerance) ||
            measured_half_period > (expected_clk_count + tolerance)) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected SCK half-period of %0d clk cycles, got %0d",
                   presc_value, expected_clk_count, measured_half_period);
        end

        // Verify that the full period is approximately twice the half period (symmetric clock)
        if (measured_full_period < (2 * measured_half_period - tolerance) ||
            measured_full_period > (2 * measured_half_period + tolerance)) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d: SCK period (%0d) is not twice the half-period (%0d)",
                   presc_value, measured_full_period, measured_half_period);
        end

        $display("INFO: [REQ_04] Prescaler %0d: Terminal count %0d verified (half-period = %0d clk cycles)",
                 presc_value, expected_term_count, measured_half_period);
    endtask

    // Task to verify fallback terminal count (prescaler not set, should default to 1)
    task automatic verify_fallback_terminal_count;
        int measured_half_period;
        int measured_full_period;
        int expected_clk_count;

        // After reset, prescaler is 0, which maps to terminal count 1
        // Verify explicitly by measuring SCK period with prescaler 0
        expected_clk_count = TC_PRESC_0 + 1;  // Terminal count 1 -> 2 clk cycles per half-period

        measure_sck_period(3'd0, measured_half_period, measured_full_period);

        if (measured_half_period != expected_clk_count) begin
            $fatal(1, "FAIL: [REQ_04] Fallback terminal count: Expected half-period of %0d, got %0d",
                   expected_clk_count, measured_half_period);
        end

        $display("INFO: [REQ_04] Fallback terminal count (1) verified (half-period = %0d clk cycles)",
                 measured_half_period);
    endtask

    // Main test sequence
    initial begin
        $display("==============================================");
        $display("Starting REQ_04: Prescaler Demultiplexer Tests");
        $display("==============================================");

        // Initialize
        reset_dut();

        // Test all 8 prescaler values
        verify_prescaler_mapping(3'd0, TC_PRESC_0);
        verify_prescaler_mapping(3'd1, TC_PRESC_1);
        verify_prescaler_mapping(3'd2, TC_PRESC_2);
        verify_prescaler_mapping(3'd3, TC_PRESC_3);
        verify_prescaler_mapping(3'd4, TC_PRESC_4);
        verify_prescaler_mapping(3'd5, TC_PRESC_5);
        verify_prescaler_mapping(3'd6, TC_PRESC_6);
        verify_prescaler_mapping(3'd7, TC_PRESC_7);

        // Verify fallback terminal count
        verify_fallback_terminal_count();

        // Additional verification: Check that counter advances from 0 to terminal count
        // by verifying that SCK toggles at the correct rate for each prescaler
        $display("INFO: [REQ_04] All prescaler mappings verified successfully");

        $display("PASS: [REQ_04]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;  // 1ms timeout
        $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete");
    end

endmodule
