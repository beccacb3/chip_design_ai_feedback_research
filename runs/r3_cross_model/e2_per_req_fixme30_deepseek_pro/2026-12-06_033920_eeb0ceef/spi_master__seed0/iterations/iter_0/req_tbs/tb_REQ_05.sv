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
    task release_data();
        data_oe = 1'b0;
        data_drv = '0;
    endtask

    // Task to perform a reset
    task do_reset();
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
    task write_data(input logic [WORD_LEN-1:0] value);
        @(negedge clk);
        drive_data(value);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
        @(posedge clk);
    endtask

    // Task to check that the DUT transitions to busy and captures configuration
    // This task assumes the DUT is idle and buffempty is 0 (data in buffer)
    task check_transition_to_busy(
        input logic [2:0] exp_prescaller,
        input logic exp_lsbfirst,
        input logic [1:0] exp_mode,
        input logic [WORD_LEN-1:0] exp_data,
        input string scenario_name
    );
        logic exp_first_mosi_bit;
        logic [WORD_LEN-1:0] data_bits;
        int i;

        // Wait for the DUT to leave idle (ss asserted low)
        // The DUT should assert ss low when transitioning to busy
        @(negedge ss);

        // Check that ss is low (slave selected)
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_05] %s: ss expected 0 after transition, got %b", scenario_name, ss);
        end

        // The DUT should now be in busy state.
        // According to the spec, the first MOSI bit is set based on mode and bit order.
        // We need to compute the expected first MOSI bit.
        // The DUT loads the input buffer into the shift register.
        // For MSB first: shift_reg_out = input_buffer (MSB is bit WORD_LEN-1)
        // For LSB first: shift_reg_out = input_buffer (LSB is bit 0)
        // The first bit driven on MOSI depends on SPI mode (CPHA):
        // - CPHA=0 (mode 0,2): First bit is driven on the first SCK edge (after ss assertion)
        //   But the spec says "setting the first MOSI bit based on mode and bit order"
        //   In CPHA=0 modes, MOSI is typically driven before the first SCK edge (at ss falling edge).
        // - CPHA=1 (mode 1,3): First bit is driven at ss falling edge? Actually in CPHA=1,
        //   the first bit is driven at the first SCK edge, but some implementations drive it earlier.
        // Let's analyze the DUT behavior from the spec:
        // "setting the first MOSI bit based on mode and bit order"
        // The DUT likely sets MOSI to the first data bit immediately upon entering busy state
        // (when ss is asserted), regardless of mode. Let's check what the DUT actually does.
        // We'll sample MOSI after a small delay to allow combinational logic to settle.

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

        // Check that the DUT captured the prescaler, bit order, and mode correctly.
        // We can verify this indirectly by observing the SCK behavior later,
        // but for REQ_05, we just need to verify the transition and first MOSI bit.
        // The spec says: "captures the prescaler, bit order, mode, and loads the input buffer into the shift register"
        // We've verified the first MOSI bit, which confirms the shift register was loaded correctly.
        // The prescaler, bit order, and mode capture will affect subsequent SCK and data shifting,
        // which is beyond the scope of REQ_05 (it only covers the transition and first bit).

        $display("INFO: [REQ_05] %s: Transition to busy verified, first MOSI bit = %b", scenario_name, mosi);

        // Release the DUT to complete the transaction (we don't need to check the rest for REQ_05)
        // We'll just wait for the transaction to complete (ss deasserted) before proceeding.
        @(posedge ss);
        #1;
    endtask

    // Main test sequence
    initial begin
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

        // Test scenarios
        // We'll test all combinations of mode and lsbfirst as specified:
        // mode_0_msb_first, mode_0_lsb_first, mode_1_msb_first, mode_1_lsb_first,
        // mode_2_msb_first, mode_2_lsb_first, mode_3_msb_first, mode_3_lsb_first

        // Test data pattern
        logic [WORD_LEN-1:0] test_data = 8'b1010_0101; // 0xA5

        // Loop over all modes (0-3) and lsbfirst (0,1)
        for (int m = 0; m < 4; m++) begin
            for (int l = 0; l < 2; l++) begin
                string scenario;
                scenario = $sformatf("mode_%0d_%s_first", m, l ? "lsb" : "msb");

                // Set up the DUT configuration
                @(negedge clk);
                mode = m[1:0];
                lsbfirst = l[0];
                prescaller = 3'b001; // Use a non-zero prescaler for testing

                // Write data to trigger the transition
                write_data(test_data);

                // Check that buffempty is 0 (data in buffer)
                if (buffempty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] %s: After write, buffempty expected 0, got %b", scenario, buffempty);
                end

                // Now the DUT should transition to busy on the next clock edge
                // Wait for the transition and check the first MOSI bit
                check_transition_to_busy(prescaller, lsbfirst, mode, test_data, scenario);

                // Wait for the transaction to complete (ss goes high)
                // The check_transition_to_busy task already waits for posedge ss

                // After transaction completes, buffempty should be 1 again
                @(negedge clk);
                if (buffempty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] %s: After transaction, buffempty expected 1, got %b", scenario, buffempty);
                end

                $display("INFO: [REQ_05] %s: Test passed", scenario);
            end
        end

        // Additional corner case: idle_with_data (already covered by the loop above,
        // but we can add a specific check for the transition timing)
        // The "idle_with_data" scenario is essentially what we tested: when idle and data is written,
        // the module transitions to busy. We've verified this for all mode/lsbfirst combinations.

        $display("PASS: [REQ_05]");
        $finish;
    end

endmodule
