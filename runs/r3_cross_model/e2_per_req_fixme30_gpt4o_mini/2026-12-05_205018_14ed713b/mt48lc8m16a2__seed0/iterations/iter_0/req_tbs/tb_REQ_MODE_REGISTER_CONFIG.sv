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
    mt48lc8m16a2 #() dut (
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

        // Test: Load Mode Register when all banks are precharged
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
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate load mode register
        Addr = 12'b000000000000; // Example address for mode register
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Deactivate
        #10;

        // Check if mode register is loaded correctly
        // Assuming mode register is stored in a register in DUT
        // Check expected values (example values)
        if (dut.Mode_reg !== 12'b000000000000) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Mode register not loaded correctly");
        end
    endtask

    // Task to precharge all banks
    task precharge_all_banks();
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate precharge command
        Addr = 12'b000000000000; // Address for precharge
        #10; // Wait for a clock cycle
        Cs_n = 1; Ras_n = 1; // Deactivate
        #10;
    endtask

    // Task to configure burst lengths
    task burst_length_configured();
        // Test for burst length configurations
        foreach (burst_length[i]) begin
            Addr = {4'b0000, i}; // Set burst length in address
            load_mode_register_all_banks_precharged();
            // Check expected burst length
            if (dut.Burst_length !== i) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length not configured correctly");
            end
        end
    endtask

    // Task to configure CAS latency
    task cas_latency_configured();
        foreach (cas_latency[i]) begin
            Addr = {4'b0000, i}; // Set CAS latency in address
            load_mode_register_all_banks_precharged();
            // Check expected CAS latency
            if (dut.CAS_latency !== i) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency not configured correctly");
            end
        end
    endtask

    // Task to configure write burst mode
    task write_burst_mode_configured();
        // Example write burst mode configuration
        Addr = 12'b000000000001; // Address for write burst mode
        load_mode_register_all_banks_precharged();
        // Check expected write burst mode
        if (dut.Write_burst_mode !== 1) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst mode not configured correctly");
        end
    endtask

    // Task to configure burst type
    task burst_type_configured();
        // Example burst type configuration
        Addr = 12'b000000000010; // Address for burst type
        load_mode_register_all_banks_precharged();
        // Check expected burst type
        if (dut.Burst_type !== 1) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst type not configured correctly");
        end
    endtask

endmodule
