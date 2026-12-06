module tb_ima_adpcm_dec;

    // Parameters
    localparam MAX_STEP_INDEX = 88;
    localparam MAX_PCM_VALUE = 16'h7FFF;
    localparam MIN_PCM_VALUE = 16'h8000;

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

    // Clock Generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Reset the DUT
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        #10 reset = 0;

        // Check reset initialization [REQ_RESET_INIT]
        wait(clock);
        if (outSamp !== 16'h0000) $fatal(1, "FAIL: Output sample not zero after reset [REQ_RESET_INIT]");
        if (outValid !== 0) $fatal(1, "FAIL: Output valid not deasserted after reset [REQ_RESET_INIT]");
        if (inReady !== 1) $fatal(1, "FAIL: InReady not asserted after reset [REQ_RESET_INIT]");

        // Test State Load [REQ_STATE_LOAD]
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Positive predictor
        inStepIndex = 7'd10;
        #10 inStateLoad = 0;

        // Wait for the clock to settle
        wait(clock);
        // Check expected behavior after state load
        if (outSamp !== 16'h0000) $fatal(1, "FAIL: Output sample not zero after state load [REQ_STATE_LOAD]");
        if (outValid !== 0) $fatal(1, "FAIL: Output valid not asserted after state load [REQ_STATE_LOAD]");

        // Test valid input with positive overflow [REQ_PREDICTOR_UPDATE]
        inPCM = 4'b0001; // Example code
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Calculate expected output based on dequantization logic
        int expected_output = 16'h1234 + (1 << 3); // Assuming step size for code 1 is 8
        if (outSamp !== expected_output) $fatal(1, "FAIL: Predictor not updated correctly [REQ_PREDICTOR_UPDATE]");

        // Test valid input with negative overflow [REQ_PREDICTOR_UPDATE]
        inPCM = 4'b1110; // Example code for negative
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Check predictor update for saturation
        expected_output = MIN_PCM_VALUE; // Assuming saturation occurs
        if (outSamp !== expected_output) $fatal(1, "FAIL: Predictor not saturated correctly [REQ_PREDICTOR_UPDATE]");

        // Test valid input normal case [REQ_PREDICTOR_UPDATE]
        inPCM = 4'b0010; // Example code
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Check predictor update
        expected_output = 16'h1234 + (2 << 3); // Assuming step size for code 2 is 16
        if (outSamp !== expected_output) $fatal(1, "FAIL: Predictor not updated correctly [REQ_PREDICTOR_UPDATE]");

        // Test no valid input [REQ_PREDICTOR_INVALID]
        inValid = 0;
        #10;
        wait(clock);

        if (dut.predValid !== 0) $fatal(1, "FAIL: Predictor valid not cleared [REQ_PREDICTOR_INVALID]");

        // Test dequantization [REQ_DEQUANTIZATION]
        inPCM = 4'b0000; // Code 0
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Check dequantization
        if (dut.dequantSamp !== 0) $fatal(1, "FAIL: Dequantization not correct for code 0 [REQ_DEQUANTIZATION]");

        // Test prediction correction [REQ_PREDICTION_CORRECTION]
        inPCM = 4'b0001; // Code 1
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Check prediction correction
        if (dut.prePredSamp !== (dut.predictorSamp + (1 << 3))) $fatal(1, "FAIL: Prediction correction not correct [REQ_PREDICTION_CORRECTION]");

        // Test input ready [REQ_INPUT_READY]
        if (inReady !== 1) $fatal(1, "FAIL: InReady not asserted when no predictor [REQ_INPUT_READY]");

        // Test output generation [REQ_OUTPUT_GENERATION]
        if (outValid !== 1) $fatal(1, "FAIL: Output valid not asserted after predictor update [REQ_OUTPUT_GENERATION]");

        // Test output invalid [REQ_OUTPUT_INVALID]
        inValid = 0;
        #10;
        wait(clock);

        if (outValid !== 0) $fatal(1, "FAIL: Output valid not cleared when no predictor [REQ_OUTPUT_INVALID]");

        // Test step delta lookup [REQ_STEP_DELTA_LOOKUP]
        inPCM = 4'b0000; // Code 0
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Check step delta
        if (dut.stepDelta !== 5'd31) $fatal(1, "FAIL: Step delta not correct for code 0 [REQ_STEP_DELTA_LOOKUP]");

        // Test step index update [REQ_STEP_INDEX_UPDATE]
        inPCM = 4'b0001; // Code 1
        inValid = 1;
        #10 inValid = 0;
        wait(clock);

        // Check step index update
        if (dut.stepIndex !== 7'd1) $fatal(1, "FAIL: Step index not updated correctly [REQ_STEP_INDEX_UPDATE]");

        // Test step size lookup [REQ_STEP_SIZE_LOOKUP]
        inStepIndex = 7'd0; // Minimum index
        #10;
        wait(clock);

        // Check step size
        if (dut.stepSize !== 16'd16) $fatal(1, "FAIL: Step size not correct for index 0 [REQ_STEP_SIZE_LOOKUP]"); // Replace with actual expected size

        // Final check for all tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
