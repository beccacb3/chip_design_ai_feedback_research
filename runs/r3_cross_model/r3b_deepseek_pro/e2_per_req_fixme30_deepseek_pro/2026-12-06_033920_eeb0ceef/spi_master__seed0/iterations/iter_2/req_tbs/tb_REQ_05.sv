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
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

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

    // Task to drive data onto the bidirectional bus
    task drive_data(input logic [WORD_LEN-1:0] value);
        data_drv = value;
        data_oe = 1'b1;
    endtask

    // Task to release the data bus
    task release_data;
        data_oe = 1'b0;
        data_drv = '0;
    endtask

    // Task to perform a reset
    task do_reset;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();
        @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to the DUT buffer
    // Ensures wr and data are stable at the positive clock edge
    task write_data(input logic [WORD_LEN-1:0] value);
        @(negedge clk);
        drive_data(value);
        wr = 1'b1;
        @(posedge clk);          // DUT samples here
        @(negedge clk);
        wr = 1'b0;
        release_data();
    endtask

    // Task to check that the DUT transitions to busy and captures configuration
    task check_transition_to_busy(
        input logic [2:0] exp_prescaller,
        input logic exp_lsbfirst,
        input logic [1:0] exp_mode,
        input logic [WORD_LEN-1:0] exp_data,
        input string scenario_name
    );
        logic exp_first_mosi_bit;
        logic [WORD_LEN-1:0] data_bits;

        // Wait for the DUT to leave idle (ss asserted low)
        @(negedge ss);

        // Check that ss is low (slave selected)
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_05] %s: ss expected 0 after transition, got %b", scenario_name, ss);
        end

        // Determine expected first bit
        data_bits = exp_data;
        if (exp_lsbfirst) begin
            // LSB first: first bit is data[0]
            exp_first_mosi_bit = data_bits[0];
        end else begin
            // MSB first: first bit is data[WORD_LEN-1]
            exp_first_mosi_bit = data_bits[WORD_LEN-1];
        end

        // Wait a small amount of time for MOSI to settle
        #1;

        // Check MOSI value
        if (mosi !== exp_first_mosi_bit) begin
            $fatal(1, "FAIL: [REQ_05] %s: First MOSI bit expected %b, got %b", scenario_name, exp_first_mosi_bit, mosi);
        end

        $display("INFO: [REQ_05] %s: Transition to busy verified, first MOSI bit = %b", scenario_name, mosi);

        // Wait for the transaction to complete (ss deasserted)
        @(posedge ss);
        #1;
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic [WORD_LEN-1:0] test_data;
        logic [1:0] mode_val;
        logic lsbfirst_val;
        string scenario;
        int m;
        int l;

        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();

        // Apply reset
        do_reset();

        // Verify initial state: buffempty should be 1 after reset
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_05] After reset, buffempty expected 1, got %b", buffempty);
        end

        // Test data pattern
        test_data = 8'b1010_0101; // 0xA5

        // Loop over all modes (0-3) and lsbfirst (0,1)
        for (m = 0; m < 4; m++) begin
            for (l = 0; l < 2; l++) begin
                // Convert integer loop variables to appropriate types
                mode_val = m[1:0];
                lsbfirst_val = l[0];

                scenario = $sformatf("mode_%0d_%s_first", m, l ? "lsb" : "msb");

                // Set up the DUT configuration
                @(negedge clk);
                mode = mode_val;
                lsbfirst = lsbfirst_val;
                prescaller = 3'b001; // Use a non-zero prescaler for testing

                // Write data to trigger the transition
                write_data(test_data);

                // Check that buffempty is 0 (data in buffer)
                @(negedge clk);
                if (buffempty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] %s: After write, buffempty expected 0, got %b", scenario, buffempty);
                end

                // Now the DUT should transition to busy on the next clock edge
                // Wait for the transition and check the first MOSI bit
                check_transition_to_busy(prescaller, lsbfirst_val, mode_val, test_data, scenario);

                // After transaction completes, buffempty should be 1 again
                @(negedge clk);
                if (buffempty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] %s: After transaction, buffempty expected 1, got %b", scenario, buffempty);
                end

                $display("INFO: [REQ_05] %s: Test passed", scenario);
            end
        end

        $display("PASS: [REQ_05]");
        $finish;
    end

endmodule
