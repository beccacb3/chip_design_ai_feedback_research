module tb_REQ_RESET_INIT;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 0;

        // Apply reset
        @(posedge clock);
        reset = 1; // Assert reset
        @(posedge clock);
        reset = 0; // Deassert reset

        // Wait for a clock cycle to allow DUT to process reset
        @(posedge clock);

        // Check internal states after reset
        check_reset_state();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

    // Task to check the internal state after reset
    task check_reset_state;
        // Local variables for expected values
        reg [15:0] expected_outSamp;
        reg expected_outValid;
        
        // Expected values after reset
        expected_outSamp = 16'b0;
        expected_outValid = 0;

        // Check output sample
        if (outSamp !== expected_outSamp) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Output sample not zero after reset.");
        end

        // Check output valid flag
        if (outValid !== expected_outValid) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Output valid flag not deasserted after reset.");
        end

        // Check inReady signal (assuming it should be high after reset)
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] inReady signal not asserted after reset.");
        end
    endtask

endmodule
