module tb_REQ_PREDICTION_CORRECTION;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        #CLK_PERIOD;

        // Release reset
        reset = 0;
        #CLK_PERIOD;

        // Test case 1: Subtract difference (negative difference)
        inPredictSamp = 16'h0000; // Initial prediction
        inStepIndex = 7'h01; // Step index for dequantization
        inPCM = 4'b1000; // Example input that indicates a negative difference
        inValid = 1;
        inStateLoad = 1; // Load initial state
        #CLK_PERIOD;
        inStateLoad = 0; // Clear load signal
        #CLK_PERIOD;

        // Wait for output to be valid
        wait(outValid);
        // Check output
        if (outSamp !== 16'hFF80) // Expected output after subtraction
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Incorrect output for subtract_difference");

        // Update expected prediction
        inPredictSamp = outSamp;

        // Test case 2: Add difference (positive difference)
        inPredictSamp = 16'h0000; // Reset prediction
        inStepIndex = 7'h01; // Step index for dequantization
        inPCM = 4'b0111; // Example input that indicates a positive difference
        inValid = 1;
        inStateLoad = 1; // Load initial state
        #CLK_PERIOD;
        inStateLoad = 0; // Clear load signal
        #CLK_PERIOD;

        // Wait for output to be valid
        wait(outValid);
        // Check output
        if (outSamp !== 16'h007F) // Expected output after addition
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Incorrect output for add_difference");

        // If all checks pass
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end

endmodule
