module tb_REQ_INPUT_READY;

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
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inPCM = 4'h0;

        // Apply reset
        #(CLK_PERIOD);
        reset = 0;
        #(CLK_PERIOD);

        // Test case 1: Check inReady when no predictor is valid
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h1234; // Set a predictor value
        inStepIndex = 7'h10; // Set a step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Release state load
        #(CLK_PERIOD); // Wait for DUT to process

        // Check inReady should be low since predictor is valid
        if (inReady !== 0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be low when predictor is valid.");
        end

        // Test case 2: Check inReady when predictor is not valid
        inPredictSamp = 16'h0000; // Reset predictor to indicate it's not valid
        #(CLK_PERIOD); // Wait for DUT to process

        // Check inReady should be high since predictor is not valid
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be high when predictor is not valid.");
        end

        // Test case 3: Ensure inReady remains low when predictor is valid
        inStateLoad = 1; // Load initial state again
        inPredictSamp = 16'h5678; // Set a new predictor value
        inStepIndex = 7'h20; // Set a new step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Release state load
        #(CLK_PERIOD); // Wait for DUT to process

        // Check inReady should be low since predictor is valid
        if (inReady !== 0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be low when predictor is valid.");
        end

        // Test case 4: Check inReady when predictor is not valid again
        inPredictSamp = 16'h0000; // Reset predictor to indicate it's not valid
        #(CLK_PERIOD); // Wait for DUT to process

        // Check inReady should be high since predictor is not valid
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be high when predictor is not valid.");
        end

        // All tests passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
