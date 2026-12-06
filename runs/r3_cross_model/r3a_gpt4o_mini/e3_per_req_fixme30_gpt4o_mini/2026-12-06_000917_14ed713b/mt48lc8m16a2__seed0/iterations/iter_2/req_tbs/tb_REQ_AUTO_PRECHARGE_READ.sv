module tb_REQ_AUTO_PRECHARGE_READ;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    tri [data_bits - 1 : 0] Dq; // Changed to tri for inout compatibility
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
        Dq = 'bz; // High impedance

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Test cases for auto-precharge read
        test_auto_precharge_read(0);
        test_auto_precharge_read(1);
        test_auto_precharge_read(2);
        test_auto_precharge_read(3);

        // If all tests pass
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

    // Task to perform read with auto-precharge
    task test_auto_precharge_read(input int bank);
        // Local variables
        reg [data_bits - 1 : 0] expected_data;
        reg [addr_bits - 1 : 0] row_addr;
        reg [col_bits - 1 : 0] col_addr;

        // Set row and column addresses
        row_addr = bank; // Assuming row address is bank number for simplicity
        col_addr = 0; // Column address for read

        // Activate the bank
        @(posedge Clk);
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
        Addr = {row_addr, col_addr}; // Set address
        @(posedge Clk);
        Ras_n = 1; // Release Ras_n

        // Issue read command with auto-precharge
        @(posedge Clk);
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
        Addr = {bank, col_addr}; // Set address
        @(posedge Clk);
        Cas_n = 1; // Release Cas_n

        // Wait for read data to be available
        @(posedge Clk);
        expected_data = Dq; // Capture expected data

        // Wait for the read burst to complete
        @(posedge Clk);
        @(posedge Clk); // Assuming a burst length of 2 for simplicity

        // Check if bank is precharged
        @(posedge Clk);
        Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; // Precharge command
        Addr = {bank, 0}; // Precharge address
        @(posedge Clk);
        Cs_n = 1; // Release Cs_n

        // Wait for precharge to settle
        @(posedge Clk);

        // Check if bank is precharged
        if (dut.Pc_b0 == 1'b1) begin
            // Check if auto-precharge flag is cleared
            if (dut.Auto_precharge[bank] == 1'b0) begin
                // All checks passed
            end else begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Auto-precharge flag not cleared for bank %0d", bank);
            end
        end else begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d not precharged after read", bank);
        end
    endtask

endmodule
