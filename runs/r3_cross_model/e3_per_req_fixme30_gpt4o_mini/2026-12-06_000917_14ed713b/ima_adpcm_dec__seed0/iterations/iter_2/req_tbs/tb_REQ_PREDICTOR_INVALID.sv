module tb_REQ_PREDICTOR_INVALID;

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
        inValid = 0;
        inPCM = 4'b0000;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Apply reset
        #(CLK_PERIOD);
        reset = 0; // Release reset
        #(CLK_PERIOD);

        // Check initial state
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Initial outValid should be 0 after reset.");
        end

        // Test case: No valid input and neither reset nor inStateLoad asserted
        // Wait for a clock cycle
        #(CLK_PERIOD);

        // Check that outValid remains low
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 when no valid input is present.");
        end

        // Check that inReady is high (assuming DUT is ready to accept input)
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high when no valid input is present.");
        end

        // End of test
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
