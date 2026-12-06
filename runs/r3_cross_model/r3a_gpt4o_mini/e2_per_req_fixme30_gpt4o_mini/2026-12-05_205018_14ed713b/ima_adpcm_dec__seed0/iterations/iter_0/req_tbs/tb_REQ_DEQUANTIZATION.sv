module tb_REQ_DEQUANTIZATION;

    // Parameters
    localparam NUM_TESTS = 8;
    localparam STEP_SIZE_BASE = 1; // Base step size for calculations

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

        // Test cases for dequantization
        for (int i = 0; i < NUM_TESTS; i++) begin
            // Prepare input
            inPCM = i[3:0]; // Test magnitude codes 0 to 7
            inValid = 1; // Indicate valid input
            #10; // Wait for a clock cycle

            // Check output after valid input
            if (outValid) begin
                // Calculate expected dequantized sample
                int expected_dequantSamp;
                expected_dequantSamp = (inPCM[2:0] + STEP_SIZE_BASE) * (1 << (inPCM[3] ? 1 : 0)); // Adjust based on sign bit

                // Check if output matches expected value
                if (outSamp !== expected_dequantSamp) begin
                    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Expected outSamp = %0d, got %0d for inPCM = %0h", expected_dequantSamp, outSamp, inPCM);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] outValid not asserted for inPCM = %0h", inPCM);
            end

            inValid = 0; // Reset valid signal for next iteration
            #10; // Wait for next clock cycle
        end

        // If all tests pass
        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
