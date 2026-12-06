module tb_REQ_DEQUANTIZATION;

    // Parameters
    localparam int NUM_TESTS = 8;
    logic [15:0] STEP_SIZE_TABLE [0:7]; // Step size table

    // DUT signals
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
        forever #5 clock = ~clock; // 10 time units period
    end

    // Initialize step size table
    initial begin
        STEP_SIZE_TABLE[0] = 16;
        STEP_SIZE_TABLE[1] = 32;
        STEP_SIZE_TABLE[2] = 64;
        STEP_SIZE_TABLE[3] = 128;
        STEP_SIZE_TABLE[4] = 256;
        STEP_SIZE_TABLE[5] = 512;
        STEP_SIZE_TABLE[6] = 1024;
        STEP_SIZE_TABLE[7] = 2048;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        #10 reset = 0; // Release reset

        // Load initial state
        inStateLoad = 1;
        inPredictSamp = 16'h0000; // Initial predicted sample
        inStepIndex = 7'h00; // Initial step index
        #10 inStateLoad = 0;

        // Test each magnitude code
        for (int i = 0; i < NUM_TESTS; i++) begin
            // Set input values
            inPCM = i[3:0]; // Set the 4-bit ADPCM code
            inValid = 1; // Indicate that the input is valid
            #10; // Wait for a clock cycle

            // Check output validity
            if (outValid) begin
                // Calculate expected dequantized sample
                int stepSize = STEP_SIZE_TABLE[inStepIndex];
                int dequantSamp = 0;

                // Calculate the dequantized sample based on the input code
                if (inPCM[3] == 0) begin // Positive code
                    dequantSamp = stepSize * (inPCM + 1) / 2;
                end else begin // Negative code
                    dequantSamp = -stepSize * (inPCM[2:0] + 1) / 2;
                end

                // Check if the output sample matches the expected value
                if (outSamp !== (inPredictSamp + dequantSamp)) begin
                    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Output sample mismatch for inPCM=%0d: expected %0d, got %0d", inPCM, (inPredictSamp + dequantSamp), outSamp);
                end

                // Update predicted sample for the next iteration
                inPredictSamp = inPredictSamp + dequantSamp;
                inStepIndex = inStepIndex + (inPCM[2:0] == 0 ? 0 : 1); // Example step index update
                // Clamp inStepIndex to valid range
                if (inStepIndex > 7) inStepIndex = 7;
            end else begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Output not valid for inPCM=%0d", inPCM);
            end

            inValid = 0; // Reset valid signal
            #10; // Wait for a clock cycle
        end

        // End of tests
        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
