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

    // Expected values
    reg [data_bits - 1 : 0] expected_mode_reg_value;
    reg [3:0] expected_burst_length;
    reg [1:0] expected_cas_latency;
    reg expected_write_burst_mode;
    reg expected_burst_type;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test procedure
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

        // Initialize expected values
        expected_mode_reg_value = 16'h0000; // Example initialization
        expected_burst_length = 4'b0000; // Default
        expected_cas_latency = 2'b00; // Default
        expected_write_burst_mode = 1'b0; // Default
        expected_burst_type = 1'b0; // Default

        // Test: Load Mode Register when all banks are precharged
        load_mode_register_all_banks_precharged();

        // Test: Configure burst lengths
        burst_length_configured();
        
        // Test: Configure CAS latencies
        cas_latency_configured();

        // Test: Configure write burst modes
        write_burst_mode_configured();

        // Test: Configure burst types
        burst_type_configured();

        // If all tests pass
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end

    // Task to load mode register when all banks are precharged
    task load_mode_register_all_banks_precharged();
        precharge_all_banks();
        @(posedge Clk); // Wait for clock edge

        // Load mode register command
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate load mode register
        Addr = 12'h000; // Example address for mode register
        @(posedge Clk); // Wait for clock edge
        Cs_n = 1; Ras_n = 1; // Deactivate
        @(posedge Clk); // Wait for clock edge

        // Check if mode register is loaded correctly
        if (dut.Dq !== expected_mode_reg_value) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Mode register not loaded correctly");
        end
    endtask

    // Task to precharge all banks
    task precharge_all_banks();
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Precharge command
        Addr = 12'h000; // Address for precharge
        @(posedge Clk); // Wait for clock edge
        Cs_n = 1; Ras_n = 1; // Deactivate
        @(posedge Clk); // Wait for clock edge
    endtask

    // Task to configure burst lengths
    task burst_length_configured();
        foreach (expected_burst_length[i]) begin
            load_mode_register_with_burst_length(i);
            if (dut.Dq[3:0] !== i) begin // Assuming lower 4 bits represent burst length
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length not configured correctly");
            end
        end
    endtask

    // Task to load mode register with specific burst length
    task load_mode_register_with_burst_length(input int length);
        precharge_all_banks();
        @(posedge Clk); // Wait for clock edge
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = {4'b0000, length}; // Example encoding for burst length
        @(posedge Clk); // Wait for clock edge
        Cs_n = 1; Ras_n = 1; // Deactivate
        @(posedge Clk); // Wait for clock edge
    endtask

    // Task to configure CAS latencies
    task cas_latency_configured();
        foreach (expected_cas_latency[i]) begin
            load_mode_register_with_cas_latency(i);
            if (dut.Dq[5:4] !== i) begin // Assuming bits 5 and 4 represent CAS latency
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency not configured correctly");
            end
        end
    endtask

    // Task to load mode register with specific CAS latency
    task load_mode_register_with_cas_latency(input int latency);
        precharge_all_banks();
        @(posedge Clk); // Wait for clock edge
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = {4'b0000, latency}; // Example encoding for CAS latency
        @(posedge Clk); // Wait for clock edge
        Cs_n = 1; Ras_n = 1; // Deactivate
        @(posedge Clk); // Wait for clock edge
    endtask

    // Task to configure write burst modes
    task write_burst_mode_configured();
        load_mode_register_with_write_burst_mode();
        if (dut.Dq[6] !== expected_write_burst_mode) begin // Assuming bit 6 represents write burst mode
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst mode not configured correctly");
        end
    endtask

    // Task to load mode register with write burst mode
    task load_mode_register_with_write_burst_mode();
        precharge_all_banks();
        @(posedge Clk); // Wait for clock edge
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = 12'h001; // Example address for write burst mode
        @(posedge Clk); // Wait for clock edge
        Cs_n = 1; Ras_n = 1; // Deactivate
        @(posedge Clk); // Wait for clock edge
    endtask

    // Task to configure burst types
    task burst_type_configured();
        foreach (expected_burst_type[i]) begin
            load_mode_register_with_burst_type(i);
            if (dut.Dq[7] !== i) begin // Assuming bit 7 represents burst type
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst type not configured correctly");
            end
        end
    endtask

    // Task to load mode register with specific burst type
    task load_mode_register_with_burst_type(input int type);
        precharge_all_banks();
        @(posedge Clk); // Wait for clock edge
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Load mode register command
        Addr = {4'b0000, type}; // Example encoding for burst type
        @(posedge Clk); // Wait for clock edge
        Cs_n = 1; Ras_n = 1; // Deactivate
        @(posedge Clk); // Wait for clock edge
    endtask

endmodule
