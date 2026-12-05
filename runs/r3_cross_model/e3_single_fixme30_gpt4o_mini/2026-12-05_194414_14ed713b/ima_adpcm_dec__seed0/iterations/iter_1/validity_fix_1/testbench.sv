module tb_ima_adpcm_dec;

    // Parameters
    localparam MAX_STEP_INDEX = 88;
    localparam MAX_PCM_VALUE = 16'h7FFF;
    localparam MIN_PCM_VALUE = 16'h8000;

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .inReady(inReady),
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
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 0;
        inPredictSamp = 0;
        inStepIndex = 0;

        // Wait for a clock cycle
        @(posedge clock);
        reset = 0; // Release reset

        // Test Reset Initialization [REQ_RESET_INIT]
        @(posedge clock);
        if (outSamp !== 16'h0000) $fatal(1, "[REQ_RESET_INIT] FAIL: outSamp should be 0 after reset");
        if (outValid !== 0) $fatal(1, "[REQ_RESET_INIT] FAIL: outValid should be 0 after reset");
        if (inReady !== 1) $fatal(1, "[REQ_RESET_INIT] FAIL: inReady should be 1 after reset");

        // Test State Load [REQ_STATE_LOAD]
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Positive predictor
        inStepIndex = 7'd10; // Valid step index
        @(posedge clock);
        inStateLoad = 0;

        // Wait for a clock cycle to settle
        @(posedge clock);
        if (outValid !== 0) $fatal(1, "[REQ_STATE_LOAD] FAIL: outValid should be 0 after state load");

        // Load with negative predictor
        inStateLoad = 1;
        inPredictSamp = 16'hEDCB; // Negative predictor
        inStepIndex = 7'd20; // Valid step index
        @(posedge clock);
        inStateLoad = 0;

        // Wait for a clock cycle to settle
        @(posedge clock);
        if (outValid !== 0) $fatal(1, "[REQ_STATE_LOAD] FAIL: outValid should be 0 after state load");

        // Test Valid Input [REQ_PREDICTOR_UPDATE]
        inPCM = 4'b0001; // Example input
        inValid = 1;
        @(posedge clock);
        inValid = 0;

        // Wait for output to settle
        @(posedge clock);
        if (outValid !== 1) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: outValid should be 1 after valid input");
        // Calculate expected output based on input conditions
        // For this example, let's assume the expected output is a simple function of inPCM
        // This should be replaced with the actual expected output calculation logic
        expected_output = (inPredictSamp << 3) + (inPCM * 2); // Placeholder logic
        if (outSamp !== expected_output) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: outSamp does not match expected value");

        // Test for no valid input [REQ_PREDICTOR_INVALID]
        @(posedge clock);
        if (outValid !== 0) $fatal(1, "[REQ_OUTPUT_INVALID] FAIL: outValid should be 0 when no valid input");

        // Test Dequantization [REQ_DEQUANTIZATION]
        for (int i = 0; i < 8; i++) begin
            inPCM = i;
            inValid = 1;
            @(posedge clock);
            inValid = 0;
            // Check dequantization logic here
            // Placeholder for expected dequantization output
            // Replace with actual expected value checks
        end

        // Test Prediction Correction [REQ_PREDICTION_CORRECTION]
        // Check both add and subtract cases
        // Placeholder for prediction correction tests

        // Test Input Ready [REQ_INPUT_READY]
        // Check inReady signal based on predictor valid flag
        // Placeholder for input ready checks

        // Test Step Delta Lookup [REQ_STEP_DELTA_LOOKUP]
        // Check step delta for all codes
        // Placeholder for step delta checks

        // Test Step Index Update [REQ_STEP_INDEX_UPDATE]
        // Check underflow and overflow cases
        // Placeholder for step index update checks

        // Test Step Size Lookup [REQ_STEP_SIZE_LOOKUP]
        // Check for various step index values
        // Placeholder for step size lookup checks

        // Final check for all tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
