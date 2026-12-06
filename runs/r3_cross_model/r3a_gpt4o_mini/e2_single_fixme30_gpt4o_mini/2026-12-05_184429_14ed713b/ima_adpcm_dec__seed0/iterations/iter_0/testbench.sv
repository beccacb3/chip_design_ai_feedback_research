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
        // Reset DUT
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        #10 reset = 0;

        // Test Reset Initialization [REQ_RESET_INIT]
        if (outSamp !== 16'h0000) $fatal(1, "FAIL: Output sample not zero after reset [REQ_RESET_INIT]");
        if (outValid !== 0) $fatal(1, "FAIL: Output valid not deasserted after reset [REQ_RESET_INIT]");
        if (inReady !== 1) $fatal(1, "FAIL: InReady not asserted after reset [REQ_RESET_INIT]");

        // Test State Load [REQ_STATE_LOAD]
        inPredictSamp = 16'h1234;
        inStepIndex = 7'd10;
        inStateLoad = 1;
        #10 inStateLoad = 0;

        if (dut.predictorSamp !== (16'h1234 << 3)) $fatal(1, "FAIL: Predictor sample not loaded correctly [REQ_STATE_LOAD]");
        if (dut.stepIndex !== 7'd10) $fatal(1, "FAIL: Step index not loaded correctly [REQ_STATE_LOAD]");
        if (dut.predValid !== 0) $fatal(1, "FAIL: Predictor valid not cleared after state load [REQ_STATE_LOAD]");

        // Test Valid Input Scenarios [REQ_PREDICTOR_UPDATE]
        inPCM = 4'b0001; // Example input
        inValid = 1;
        #10 inValid = 0;

        // Check for predictor update
        if (dut.predictorSamp !== expected_predictor) $fatal(1, "FAIL: Predictor not updated correctly [REQ_PREDICTOR_UPDATE]");
        if (dut.predValid !== 1) $fatal(1, "FAIL: Predictor valid not set after valid input [REQ_PREDICTOR_UPDATE]");

        // Test Predictor Invalid [REQ_PREDICTOR_INVALID]
        inValid = 0;
        #10;

        if (dut.predValid !== 0) $fatal(1, "FAIL: Predictor valid not cleared when no valid input [REQ_PREDICTOR_INVALID]");

        // Test Dequantization [REQ_DEQUANTIZATION]
        // Test for all magnitude codes
        for (int i = 0; i < 8; i++) begin
            inPCM = i;
            // Assume stepSize is set correctly before this
            #10;
            // Check dequantized difference
            if (dut.dequantSamp !== expected_dequant[i]) $fatal(1, "FAIL: Dequantization failed for code %0d [REQ_DEQUANTIZATION]", i);
        end

        // Test Prediction Correction [REQ_PREDICTION_CORRECTION]
        // Test both add and subtract scenarios
        inPCM = 4'b0001; // Positive
        #10;
        if (dut.prePredSamp !== expected_add) $fatal(1, "FAIL: Prediction correction failed for add [REQ_PREDICTION_CORRECTION]");
        
        inPCM = 4'b1111; // Negative
        #10;
        if (dut.prePredSamp !== expected_subtract) $fatal(1, "FAIL: Prediction correction failed for subtract [REQ_PREDICTION_CORRECTION]");

        // Test Input Ready [REQ_INPUT_READY]
        if (dut.inReady !== 1) $fatal(1, "FAIL: InReady not asserted when no predictor valid [REQ_INPUT_READY]");

        // Test Output Generation [REQ_OUTPUT_GENERATION]
        // Assume predictor valid is set
        #10;
        if (outSamp !== expected_output) $fatal(1, "FAIL: Output sample not generated correctly [REQ_OUTPUT_GENERATION]");
        if (outValid !== 1) $fatal(1, "FAIL: Output valid not set after output generation [REQ_OUTPUT_GENERATION]");

        // Test Output Invalid [REQ_OUTPUT_INVALID]
        dut.predValid = 0;
        #10;
        if (outValid !== 0) $fatal(1, "FAIL: Output valid not cleared when predictor valid is not set [REQ_OUTPUT_INVALID]");

        // Test Step Delta Lookup [REQ_STEP_DELTA_LOOKUP]
        for (int j = 0; j < 8; j++) begin
            inPCM = j;
            #10;
            if (dut.stepDelta !== expected_delta[j]) $fatal(1, "FAIL: Step delta lookup failed for code %0d [REQ_STEP_DELTA_LOOKUP]", j);
        end

        // Test Step Index Update [REQ_STEP_INDEX_UPDATE]
        // Test underflow, overflow, and normal cases
        inStepIndex = 7'd0; // Underflow
        inValid = 1;
        #10;
        if (dut.stepIndex !== 7'd0) $fatal(1, "FAIL: Step index not clamped at underflow [REQ_STEP_INDEX_UPDATE]");

        inStepIndex = 7'd89; // Overflow
        #10;
        if (dut.stepIndex !== MAX_STEP_INDEX) $fatal(1, "FAIL: Step index not clamped at overflow [REQ_STEP_INDEX_UPDATE]");

        inStepIndex = 7'd50; // Normal
        #10;
        if (dut.stepIndex !== 7'd50) $fatal(1, "FAIL: Step index not updated correctly [REQ_STEP_INDEX_UPDATE]");

        // Test Step Size Lookup [REQ_STEP_SIZE_LOOKUP]
        // Check for various step index values
        for (int k = 0; k <= MAX_STEP_INDEX; k++) begin
            inStepIndex = k;
            #10;
            if (dut.stepSize !== expected_step_size[k]) $fatal(1, "FAIL: Step size lookup failed for index %0d [REQ_STEP_SIZE_LOOKUP]", k);
        end

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
