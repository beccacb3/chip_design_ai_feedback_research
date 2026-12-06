module tb_REQ_DEQUANTIZATION;

    // Parameters
    localparam NUM_TESTS = 8;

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

    // Step size lookup table (example values, replace with actual values)
    reg [15:0] step_size_table[0:127];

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
        step_size_table[0] = 16'd16;
        step_size_table[1] = 16'd32;
        step_size_table[2] = 16'd64;
        step_size_table[3] = 16'd128;
        step_size_table[4] = 16'd256;
        step_size_table[5] = 16'd512;
        step_size_table[6] = 16'd1024;
        step_size_table[7] = 16'd2048;
        // Initialize other entries as needed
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

        // Test cases for magnitude codes
        for (int i = 0; i < NUM_TESTS; i++) begin
            // Set inPCM based on the magnitude code
            inPCM = i[3:0]; // 0 to 7
            inValid = 1; // Indicate valid input
            #10; // Wait for a clock cycle

            // Check output validity
            if (outValid) begin
                // Calculate expected dequantized sample
                int expected_dequantSamp;
                expected_dequantSamp = compute_expected_dequantSamp(inPCM, inStepIndex);

                // Check if the output sample matches the expected value
                if (outSamp !== expected_dequantSamp) begin
                    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Expected %0d, got %0d for inPCM = %0h", expected_dequantSamp, outSamp, inPCM);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Output not valid for inPCM = %0h", inPCM);
            end

            inValid = 0; // Reset valid signal for next iteration
            #10; // Wait for next clock cycle
        end

        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

    // Function to compute expected dequantized sample
    function int compute_expected_dequantSamp(input logic [3:0] pcm_code, input logic [6:0] step_index);
        // Local variables
        int step_size;
        int delta;

        // Get step size from the table
        step_size = step_size_table[step_index];

        // Calculate delta based on the lower three bits of the pcm_code
        case (pcm_code)
            4'b0000: delta = 0;
            4'b0001: delta = step_size >> 3; // 1/8 of step size
            4'b0010: delta = step_size >> 2; // 1/4 of step size
            4'b0011: delta = step_size >> 1; // 1/2 of step size
            4'b0100: delta = step_size;       // full step size
            4'b0101: delta = step_size + (step_size >> 1); // 1.5 * step size
            4'b0110: delta = step_size + (step_size >> 2); // 1.25 * step size
            4'b0111: delta = step_size + (step_size >> 3); // 1.125 * step size
            default: delta = 0;
        endcase

        // Return the dequantized sample
        return delta; // Adjust this logic based on actual dequantization logic
    endfunction

endmodule
