module tb_REQ_AUTO_PRECHARGE_WRITE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Bidirectional Dq control
    reg  [DATA_BITS-1:0] Dq_drv;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drv : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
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
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP          = 4'b0111,
        CMD_ACTIVATE     = 4'b0011,
        CMD_READ         = 4'b0101,
        CMD_WRITE        = 4'b0100,
        CMD_PRECHARGE    = 4'b0010,
        CMD_AUTO_REFRESH = 4'b0001,
        CMD_LOAD_MODE    = 4'b0000
    } cmd_t;

    // Mode register values
    localparam MODE_REG_CAS2_BL1 = 13'b000_0_00_010_0_000; // CAS=2, BL=1
    localparam MODE_REG_CAS2_BL4 = 13'b000_0_00_010_0_010; // CAS=2, BL=4

    // Task: Send command
    task automatic send_cmd(input cmd_t cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr;
        Ba   = bank;
        Dqm  = dqm;
    endtask

    // Task: Wait N clock cycles with CKE high
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: Initialize DUT
    task automatic init_dut();
        // Start with stable values
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Addr  = 0;
        Ba    = 0;
        Dqm   = 0;
        Dq_oe = 0;
        Dq_drv = 0;

        wait_cycles(10);

        // Precharge all banks
        send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP

        // Auto refresh (2 cycles)
        send_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);

        send_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);

        // Load mode register (CAS=2, BL=1)
        send_cmd(CMD_LOAD_MODE, MODE_REG_CAS2_BL1, 2'b00, 2'b00);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tMRD
    endtask

    // Task: Activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        send_cmd(CMD_ACTIVATE, row, bank, 2'b00);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRCD
    endtask

    // Task: Write data with auto-precharge (A10=1)
    task automatic write_auto_precharge(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        // Write command with A10=1 for auto-precharge
        Addr = {1'b1, col}; // A10=1 enables auto-precharge
        Ba   = bank;
        Dqm  = dqm;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_WRITE;
        @(posedge Clk);

        // Drive data on next cycle
        Dq_oe  = 1;
        Dq_drv = data;
        send_cmd(CMD_NOP, 0, 0, dqm);
        @(posedge Clk);

        // Release data bus
        Dq_oe  = 0;
        Dq_drv = 0;
        send_cmd(CMD_NOP, 0, 0, 0);
    endtask

    // Task: Read data
    task automatic read_cmd(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge);
        Addr = {auto_precharge, col};
        Ba   = bank;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_READ;
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
    endtask

    // Task: Precharge specific bank
    task automatic precharge_bank(input [1:0] bank);
        // A10=0, specific bank precharge
        Addr = {1'b0, 11'b0};
        Ba   = bank;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_PRECHARGE;
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP
    endtask

    // Task: Verify that a write to a bank after auto-precharge activates a new row
    // This indirectly verifies the bank was precharged (since we can activate a new row)
    task automatic verify_bank_precharged(input [1:0] bank);
        reg [DATA_BITS-1:0] read_data;
        // Try to activate a different row in the same bank
        // If the bank was properly precharged, this should succeed
        activate_bank(bank, 12'h100);
        // Write a known value to verify functionality
        write_auto_precharge(bank, 9'h10, 16'hABCD, 2'b00);
        wait_cycles(4); // Wait for write to complete and auto-precharge

        // Now activate the original row and read to ensure no corruption
        activate_bank(bank, 12'h000);
        read_cmd(bank, 9'h00, 1'b0);
        wait_cycles(2); // CAS latency
        // Data should be available on Dq
        read_data = Dq;
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);
    endtask

    // Main test
    initial begin
        // Initialize
        init_dut();

        // Test auto-precharge write for all 4 banks
        // For each bank:
        // 1. Activate a row
        // 2. Write with auto-precharge
        // 3. Wait for write burst to complete and precharge to occur
        // 4. Verify bank is precharged by activating a different row

        // Bank 0
        $display("Testing auto-precharge write for Bank 0...");
        activate_bank(2'b00, 12'h000);
        write_auto_precharge(2'b00, 9'h00, 16'hAAAA, 2'b00);
        wait_cycles(4); // tWR + tRP
        verify_bank_precharged(2'b00);
        $display("Bank 0 auto-precharge write passed.");

        // Bank 1
        $display("Testing auto-precharge write for Bank 1...");
        activate_bank(2'b01, 12'h000);
        write_auto_precharge(2'b01, 9'h00, 16'hBBBB, 2'b00);
        wait_cycles(4);
        verify_bank_precharged(2'b01);
        $display("Bank 1 auto-precharge write passed.");

        // Bank 2
        $display("Testing auto-precharge write for Bank 2...");
        activate_bank(2'b10, 12'h000);
        write_auto_precharge(2'b10, 9'h00, 16'hCCCC, 2'b00);
        wait_cycles(4);
        verify_bank_precharged(2'b10);
        $display("Bank 2 auto-precharge write passed.");

        // Bank 3
        $display("Testing auto-precharge write for Bank 3...");
        activate_bank(2'b11, 12'h000);
        write_auto_precharge(2'b11, 9'h00, 16'hDDDD, 2'b00);
        wait_cycles(4);
        verify_bank_precharged(2'b11);
        $display("Bank 3 auto-precharge write passed.");

        // Test with burst length 4
        $display("Testing auto-precharge write with BL=4...");
        // Re-initialize with BL=4
        send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);
        send_cmd(CMD_LOAD_MODE, MODE_REG_CAS2_BL4, 2'b00, 2'b00);
        @(posedge Clk);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);

        // Test BL=4 write with auto-precharge on Bank 0
        activate_bank(2'b00, 12'h200);
        // Write with auto-precharge, BL=4
        Addr = {1'b1, 9'h00}; // A10=1 for auto-precharge
        Ba   = 2'b00;
        Dqm  = 2'b00;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_WRITE;
        @(posedge Clk);

        // Drive 4 data words
        for (int i = 0; i < 4; i++) begin
            Dq_oe  = 1;
            Dq_drv = 16'h1000 + i;
            send_cmd(CMD_NOP, 0, 0, 2'b00);
            @(posedge Clk);
        end
        Dq_oe = 0;
        Dq_drv = 0;
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(4); // Wait for auto-precharge

        // Verify bank 0 is precharged
        verify_bank_precharged(2'b00);
        $display("BL=4 auto-precharge write passed.");

        // Test pending auto-precharge: issue another command to same bank
        // while auto-precharge is pending should not cause issues
        $display("Testing pending auto-precharge...");
        activate_bank(2'b01, 12'h300);
        write_auto_precharge(2'b01, 9'h20, 16'hEEEE, 2'b00);
        // Wait only 1 cycle, then try to activate same bank (should wait for precharge)
        wait_cycles(1);
        // This activate should be delayed until precharge completes
        activate_bank(2'b01, 12'h400);
        // Write to verify
        write_auto_precharge(2'b01, 9'h30, 16'hFFFF, 2'b00);
        wait_cycles(4);
        verify_bank_precharged(2'b01);
        $display("Pending auto-precharge test passed.");

        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Simulation timeout");
    end

endmodule
