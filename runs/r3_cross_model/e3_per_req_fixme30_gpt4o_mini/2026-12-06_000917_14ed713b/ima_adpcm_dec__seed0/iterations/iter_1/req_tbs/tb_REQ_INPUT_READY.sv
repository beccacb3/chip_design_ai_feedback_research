module tb_REQ_INPUT_READY;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         clock;
    reg         reset;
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
        #(CLK_PERIOD) reset = 0;
        #(CLK_PERIOD) reset = 1;

        // Test case 1: Check inReady when no predictor is valid
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h1234; // Set a predictor value
        inStepIndex = 7'h10; // Set a step index
        #(CLK_PERIOD) inStateLoad = 0; // Release state load

        // Wait for a clock cycle to settle
        #(CLK_PERIOD);
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be asserted when no predictor is valid.");
        end

        // Test case 2: Check inReady when predictor is valid
        inPredictSamp = 16'h0000; // Reset predictor to indicate it's not valid
        #(CLK_PERIOD); // Wait for a clock cycle to allow DUT to process
        if (inReady) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should not be asserted when predictor is valid.");
        end

        // Test case 3: Check inReady after loading a new predictor
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h5678; // Set a new predictor value
        inStepIndex = 7'h20; // Set a new step index
        #(CLK_PERIOD) inStateLoad = 0; // Release state load

        // Wait for a clock cycle to settle
        #(CLK_PERIOD);
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be asserted after loading a new predictor.");
        end

        // Finalize test
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
