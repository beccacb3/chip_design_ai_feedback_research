module tb_REQ_STEP_SIZE_LOOKUP;

    // DUT signals
    logic clock;
    logic reset;
    logic [3:0] inPCM;
    logic inValid;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;
    logic inReady;

    // DUT instance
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
        reset = 1;
        #10 reset = 0; // Release reset
        test_step_size_lookup();
        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

    // Test task for step size lookup
    task test_step_size_lookup();
        logic [15:0] expected_step_size;
        logic [6:0] step_indices[0:3]; // Test cases
        logic [15:0] step_sizes[0:88]; // Step size lookup table

        // Initialize step size lookup table (example values)
        initial begin
            for (int i = 0; i < 89; i++) begin
                step_sizes[i] = (i < 88) ? (i * 100) : 8800; // Example step sizes
            end
        end

        // Define test cases
        step_indices[0] = 7'd0;   // Minimum index
        step_indices[1] = 7'd88;  // Maximum valid index
        step_indices[2] = 7'd89;  // Out of range index
        step_indices[3] = 7'd42;  // Intermediate index

        // Loop through test cases
        foreach (step_indices[i]) begin
            inStepIndex = step_indices[i];
            inStateLoad = 1;
            inPredictSamp = 16'd0; // Dummy value
            #10; // Wait for state load
            inStateLoad = 0;
            #10; // Wait for output to settle

            // Determine expected step size
            expected_step_size = (inStepIndex < 89) ? step_sizes[inStepIndex] : step_sizes[88];

            // Check output validity
            if (outValid) begin
                if (expected_step_size !== outSamp) begin
                    $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", expected_step_size, outSamp);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Output not valid for step index %0d", inStepIndex);
            end
        end
    endtask

endmodule
