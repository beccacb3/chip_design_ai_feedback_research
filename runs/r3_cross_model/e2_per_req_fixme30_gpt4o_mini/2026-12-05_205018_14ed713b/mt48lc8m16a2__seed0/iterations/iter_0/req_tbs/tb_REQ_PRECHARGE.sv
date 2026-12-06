module tb_REQ_PRECHARGE;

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
        Cs_n = 0; // Enable chip
        We_n = 1; // Not a write
        Ras_n = 1; // Not activate
        Cas_n = 1; // Not read
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;

        // Test Precharge All Banks
        precharge_all_banks();
        // Test Precharge Individual Banks
        precharge_bank(0);
        precharge_bank(1);
        precharge_bank(2);
        precharge_bank(3);
        // Test Precharge Active Banks
        precharge_active_bank(0);
        precharge_active_bank(1);
        precharge_active_bank(2);
        precharge_active_bank(3);
        // Test Precharge All with Active Bank
        precharge_all_with_active_bank();

        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

    // Task to Precharge All Banks
    task precharge_all_banks;
        begin
            // Activate all banks first
            activate_all_banks();
            // Precharge all banks
            Addr = 12'h000; // Address for precharge command
            Ba = 2'b11; // A10 high for all banks
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank states
            if (dut.Pc_b0 !== 1 || dut.Pc_b1 !== 1 || dut.Pc_b2 !== 1 || dut.Pc_b3 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge all banks failed");
        end
    endtask

    // Task to Precharge a Specific Bank
    task precharge_bank(input int bank);
        begin
            // Activate the bank first
            activate_bank(bank);
            // Precharge the specified bank
            Addr = 12'h000; // Address for precharge command
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank state
            if (bank == 0 && dut.Pc_b0 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 0 failed");
            else if (bank == 1 && dut.Pc_b1 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 1 failed");
            else if (bank == 2 && dut.Pc_b2 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 2 failed");
            else if (bank == 3 && dut.Pc_b3 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 3 failed");
        end
    endtask

    // Task to Precharge Active Bank
    task precharge_active_bank(input int bank);
        begin
            // Activate the bank
            activate_bank(bank);
            // Precharge the bank
            Addr = 12'h000; // Address for precharge command
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank state
            if (bank == 0 && dut.Pc_b0 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 0 failed");
            else if (bank == 1 && dut.Pc_b1 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 1 failed");
            else if (bank == 2 && dut.Pc_b2 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 2 failed");
            else if (bank == 3 && dut.Pc_b3 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 3 failed");
        end
    endtask

    // Task to Precharge All with Active Bank
    task precharge_all_with_active_bank;
        begin
            // Activate all banks first
            activate_all_banks();
            // Precharge all banks
            Addr = 12'h000; // Address for precharge command
            Ba = 2'b11; // A10 high for all banks
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank states
            if (dut.Pc_b0 !== 1 || dut.Pc_b1 !== 1 || dut.Pc_b2 !== 1 || dut.Pc_b3 !== 1) 
                $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge all with active bank failed");
        end
    endtask

    // Task to Activate All Banks
    task activate_all_banks;
        begin
            for (int i = 0; i < 4; i++) begin
                activate_bank(i);
            end
        end
    endtask

    // Task to Activate a Specific Bank
    task activate_bank(input int bank);
        begin
            Addr = 12'h000; // Address for activate command
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle
        end
    endtask

endmodule
