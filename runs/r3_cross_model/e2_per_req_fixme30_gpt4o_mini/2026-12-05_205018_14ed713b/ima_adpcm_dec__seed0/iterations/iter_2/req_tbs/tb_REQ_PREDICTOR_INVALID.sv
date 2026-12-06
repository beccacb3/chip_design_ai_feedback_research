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
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .inReady(inReady),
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
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Apply reset
        #(CLK_PERIOD);
        reset = 0; // Release reset

        // Wait for a few clock cycles without valid input
        #(CLK_PERIOD * 5);

        // Check that outValid is low and predictor is invalid
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low when no valid input is present.");
        end

        // Check that inReady is high (assuming DUT is ready to accept input)
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high when no valid input is present.");
        end

        // Check that outSamp is unchanged (should be zero or previous value)
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outSamp should be unchanged when no valid input is present.");
        end

        // Load initial state
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'b0000001;  // Arbitrary initial step index
        #(CLK_PERIOD);
        inStateLoad = 0;

        // Wait for a few clock cycles to allow DUT to process the state load
        #(CLK_PERIOD * 5);

        // Check that outValid is still low after loading state without valid input
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after loading state without valid input.");
        end

        // Final check for predictor validity
        if (outSamp !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outSamp should reflect the loaded predictor sample when no valid input is present.");
        end

        // If all checks pass
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
