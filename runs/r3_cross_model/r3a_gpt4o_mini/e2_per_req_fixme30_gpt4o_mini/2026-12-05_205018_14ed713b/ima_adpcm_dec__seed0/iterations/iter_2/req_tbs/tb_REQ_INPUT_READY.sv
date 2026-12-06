module tb_REQ_INPUT_READY;

    // Parameters
    localparam CLK_PERIOD = 10;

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

    // Clock Generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test Procedure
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

        // Test Case 1: Check inReady when no predictor
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h0000; // No valid predictor
        inStepIndex = 7'h00; // Initial step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Release state load

        // Wait for a clock cycle to settle
        #(CLK_PERIOD);
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be high when no predictor is valid.");
        end

        // Test Case 2: Check not inReady when predictor is valid
        inPredictSamp = 16'h1234; // Set a valid predictor
        #(CLK_PERIOD); // Wait for a clock cycle before asserting inValid
        inValid = 1; // Indicate that inPCM is valid
        #(CLK_PERIOD); // Wait for the next clock cycle
        inValid = 0; // Release inValid

        // Wait for a clock cycle to settle
        #(CLK_PERIOD);
        if (inReady) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be low when predictor is valid.");
        end

        // Test Case 3: Reset condition
        reset = 1; // Assert reset
        #(CLK_PERIOD);
        reset = 0; // Deassert reset

        // Check inReady after reset
        #(CLK_PERIOD);
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady should be high after reset when no predictor is valid.");
        end

        // End of tests
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
