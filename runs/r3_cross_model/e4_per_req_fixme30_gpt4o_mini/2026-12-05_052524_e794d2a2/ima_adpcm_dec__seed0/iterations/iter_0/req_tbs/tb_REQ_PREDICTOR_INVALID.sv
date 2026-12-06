module tb_REQ_PREDICTOR_INVALID;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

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
        inPCM = 4'b0000;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;

        // Apply reset
        #(CLK_PERIOD);
        reset = 0; // Release reset

        // Wait for a few clock cycles
        #(CLK_PERIOD * 5);

        // Check that outValid is low when no valid input is present
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low when no valid input is present.");
        end

        // Check that predictor valid flag is cleared
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high when no valid input is present.");
        end

        // Apply inStateLoad to load initial state
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'b0000110;  // Arbitrary initial value
        #(CLK_PERIOD);
        inStateLoad = 0; // Release inStateLoad

        // Wait for a few clock cycles
        #(CLK_PERIOD * 5);

        // Check that outValid is still low when no valid input is present
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after loading state without valid input.");
        end

        // Check that predictor valid flag is cleared
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high after loading state without valid input.");
        end

        // End of tests
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
