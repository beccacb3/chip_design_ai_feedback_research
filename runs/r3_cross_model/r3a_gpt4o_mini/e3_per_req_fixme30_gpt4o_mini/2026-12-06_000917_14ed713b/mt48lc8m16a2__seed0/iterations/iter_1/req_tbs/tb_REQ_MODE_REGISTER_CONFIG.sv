module tb_REQ_MODE_REGISTER_CONFIG;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    reg [data_bits - 1 : 0] Dq;
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

    // DUT Instance
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock Generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Test: Load Mode Register with all banks precharged
        load_mode_register_all_banks_precharged();

        // Test: Configure burst lengths
        burst_length_configured();
        
        // Test: Configure CAS latency
        cas_latency_configured();

        // Test: Configure write burst mode
        write_burst_mode_configured();

        // Test: Configure burst type
        burst_type_configured();

        // If all tests pass
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end

    // Task to load mode register when all banks are precharged
    task load_mode_register_all_banks_precharged();
        // Precharge all banks
        precharge_all_banks();
        
        // Load mode register command
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = 12'h000; // Example address for mode register
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Release control signals
        #10; // Wait for a clock cycle

        // Check if mode register is loaded correctly
        // Assuming mode register is accessible via some internal signal
        // Replace with actual checks based on DUT implementation
        // Here we assume the mode register is reflected in the Dq output
        if (Dq !== 12'h000) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Mode register not loaded correctly");
        end
    endtask

    // Task to precharge all banks
    task precharge_all_banks();
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Precharge command
        Addr = 12'h000; // Address for precharge
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Release control signals
        #10; // Wait for a clock cycle
    endtask

    // Task to configure burst lengths
    task burst_length_configured();
        int burst_length[4] = {1, 2, 4, 8};
        foreach (burst_length[i]) begin
            load_mode_register_with_burst_length(burst_length[i]);
            // Check if burst length is configured correctly
            if (Dq[2:0] !== burst_length[i]) begin // Assuming burst length is in the lower bits of Dq
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length not configured correctly");
            end
        end
    endtask

    // Task to load mode register with specific burst length
    task load_mode_register_with_burst_length(input int length);
        precharge_all_banks();
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = {4'b0000, length}; // Example encoding for burst length
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Release control signals
        #10; // Wait for a clock cycle
    endtask

    // Task to configure CAS latency
    task cas_latency_configured();
        int cas_latency[2] = {2, 3};
        foreach (cas_latency[i]) begin
            load_mode_register_with_cas_latency(cas_latency[i]);
            if (Dq[5:4] !== cas_latency[i]) begin // Assuming CAS latency is in specific bits of Dq
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency not configured correctly");
            end
        end
    endtask

    // Task to load mode register with specific CAS latency
    task load_mode_register_with_cas_latency(input int latency);
        precharge_all_banks();
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = {4'b0000, latency}; // Example encoding for CAS latency
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Release control signals
        #10; // Wait for a clock cycle
    endtask

    // Task to configure write burst mode
    task write_burst_mode_configured();
        load_mode_register_with_write_burst_mode();
        // Check if write burst mode is configured correctly
        if (Dq[6] !== 1'b1) begin // Assuming write burst mode is indicated by a specific bit in Dq
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst mode not configured correctly");
        end
    endtask

    // Task to load mode register with write burst mode
    task load_mode_register_with_write_burst_mode();
        precharge_all_banks();
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = 12'h001; // Example address for write burst mode
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Release control signals
        #10; // Wait for a clock cycle
    endtask

    // Task to configure burst type
    task burst_type_configured();
        int burst_type[2] = {0, 1}; // 0 for sequential, 1 for interleaved
        foreach (burst_type[i]) begin
            load_mode_register_with_burst_type(burst_type[i]);
            if (Dq[7] !== burst_type[i]) begin // Assuming burst type is indicated by a specific bit in Dq
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst type not configured correctly");
            end
        end
    endtask

    // Task to load mode register with specific burst type
    task load_mode_register_with_burst_type(input int type);
        precharge_all_banks();
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = {4'b0000, type}; // Example encoding for burst type
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Release control signals
        #10; // Wait for a clock cycle
    endtask

endmodule
