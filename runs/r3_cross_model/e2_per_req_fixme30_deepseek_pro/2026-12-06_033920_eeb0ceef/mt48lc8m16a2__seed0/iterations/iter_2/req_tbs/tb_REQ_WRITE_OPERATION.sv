`timescale 1ns / 1ps

module tb_REQ_WRITE_OPERATION;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT signals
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

    // Testbench control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_drive_en;
    assign Dq = Dq_drive_en ? Dq_drive : {DATA_BITS{1'bz}};

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];
    reg [7:0]           exp_byte_valid [0:3][0:MEM_SIZES-1][1:0]; // [bank][col][byte]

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
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register: CAS=2, BL=1
    localparam MODE_CAS2_BL1 = 13'b000_0_00_010_0_000;

    // Timing parameters (in clock cycles at 100MHz, 10ns period)
    // tRCD = 20ns -> 2 cycles
    // tWR  = 2 cycles (tWRp=15ns, tWRa=7.5ns, use 2 cycles for safety)
    // tRP  = 20ns -> 2 cycles
    localparam T_RCD_CYCLES = 2;
    localparam T_WR_CYCLES  = 2;
    localparam T_RP_CYCLES  = 2;

    // Task to send a command
    task automatic send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr;
        Ba   = bank;
        Dqm  = dqm;
        Cke  = 1'b1;
    endtask

    // Task to wait N cycles
    task automatic wait_cycles(input integer n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to initialize DUT: precharge all, load mode register
    task automatic init_dut();
        integer i, j, k;
        // Start with NOP
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);

        // Precharge all banks
        send_cmd(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 0, 0);
        wait_cycles(T_RP_CYCLES);

        // Load mode register: CAS=2, BL=1
        send_cmd(CMD_LOAD_MODE, MODE_CAS2_BL1, 0, 0);
        wait_cycles(2);

        // Clear expected memory
        for (i = 0; i < 4; i++) begin
            for (j = 0; j <= MEM_SIZES; j++) begin
                exp_mem[i][j] = 16'h0000;
                for (k = 0; k < 2; k++) begin
                    exp_byte_valid[i][j][k] = 1'b0;
                end
            end
        end
    endtask

    // Task to activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        send_cmd(CMD_ACTIVE, row, bank, 0);
        wait_cycles(1);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(T_RCD_CYCLES - 1); // tRCD total = T_RCD_CYCLES
    endtask

    // Task to write data with specific DQM
    // Data is driven for T_WR_CYCLES cycles after the write command
    task automatic write_data(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col,
        input [DATA_BITS-1:0] data,
        input [1:0] dqm,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr;
        integer i;
        addr = col;
        if (auto_precharge) addr[10] = 1'b1;

        // Issue write command
        send_cmd(CMD_WRITE, addr, bank, dqm);
        wait_cycles(1);

        // Drive data on DQ bus for T_WR_CYCLES cycles
        Dq_drive_en = 1'b1;
        Dq_drive = data;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;

        // Update expected memory
        if (dqm[0] == 1'b0) begin
            exp_mem[bank][col][7:0] = data[7:0];
            exp_byte_valid[bank][col][0] = 1'b1;
        end
        if (dqm[1] == 1'b0) begin
            exp_mem[bank][col][15:8] = data[15:8];
            exp_byte_valid[bank][col][1] = 1'b1;
        end

        // Wait for write recovery (additional cycles beyond data drive)
        wait_cycles(1);
    endtask

    // Task to read and verify data
    task automatic read_verify(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col,
        input [DATA_BITS-1:0] expected_data,
        input [1:0] dqm,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr;
        reg [DATA_BITS-1:0] read_data;
        addr = col;
        if (auto_precharge) addr[10] = 1'b1;

        // Issue read command
        send_cmd(CMD_READ, addr, bank, dqm);
        wait_cycles(1);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(1); // CAS latency = 2

        // Sample data
        read_data = Dq;
        wait_cycles(1);

        // Verify low byte
        if (dqm[0] == 1'b0) begin
            if (read_data[7:0] !== expected_data[7:0])
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read mismatch low byte: bank=%0d col=%0d exp=%02x got=%02x",
                       bank, col, expected_data[7:0], read_data[7:0]);
        end
        // Verify high byte
        if (dqm[1] == 1'b0) begin
            if (read_data[15:8] !== expected_data[15:8])
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read mismatch high byte: bank=%0d col=%0d exp=%02x got=%02x",
                       bank, col, expected_data[15:8], read_data[15:8]);
        end
    endtask

    // Task to precharge a bank
    task automatic precharge_bank(input [1:0] bank);
        send_cmd(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, bank, 0);
        wait_cycles(T_RP_CYCLES);
    endtask

    // Test: write to bank0 without auto-precharge, unmasked
    task automatic test_write_bank0_unmasked();
        $display("Test: write_bank0_unmasked");
        activate_bank(2'b00, 12'h100);
        write_data(2'b00, 12'h010, 16'hABCD, 2'b00, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h100);
        read_verify(2'b00, 12'h010, 16'hABCD, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write to bank1 without auto-precharge, unmasked
    task automatic test_write_bank1_unmasked();
        $display("Test: write_bank1_unmasked");
        activate_bank(2'b01, 12'h200);
        write_data(2'b01, 12'h020, 16'h1234, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h200);
        read_verify(2'b01, 12'h020, 16'h1234, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write to bank2 without auto-precharge, unmasked
    task automatic test_write_bank2_unmasked();
        $display("Test: write_bank2_unmasked");
        activate_bank(2'b10, 12'h300);
        write_data(2'b10, 12'h030, 16'h5678, 2'b00, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'h300);
        read_verify(2'b10, 12'h030, 16'h5678, 2'b00, 1'b0);
        precharge_bank(2'b10);
    endtask

    // Test: write to bank3 without auto-precharge, unmasked
    task automatic test_write_bank3_unmasked();
        $display("Test: write_bank3_unmasked");
        activate_bank(2'b11, 12'h400);
        write_data(2'b11, 12'h040, 16'h9ABC, 2'b00, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b11, 12'h400);
        read_verify(2'b11, 12'h040, 16'h9ABC, 2'b00, 1'b0);
        precharge_bank(2'b11);
    endtask

    // Test: write with auto-precharge
    task automatic test_write_with_auto_precharge();
        $display("Test: write_with_auto_precharge");
        activate_bank(2'b00, 12'h500);
        write_data(2'b00, 12'h050, 16'hDEAD, 2'b00, 1'b1);
        // Auto-precharge happens after write recovery; wait tWR + tRP
        wait_cycles(T_WR_CYCLES + T_RP_CYCLES);
        activate_bank(2'b00, 12'h500);
        read_verify(2'b00, 12'h050, 16'hDEAD, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write without auto-precharge (explicit)
    task automatic test_write_without_auto_precharge();
        $display("Test: write_without_auto_precharge");
        activate_bank(2'b01, 12'h600);
        write_data(2'b01, 12'h060, 16'hBEEF, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h600);
        read_verify(2'b01, 12'h060, 16'hBEEF, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write low byte masked
    task automatic test_write_low_byte_masked();
        $display("Test: write_low_byte_masked");
        activate_bank(2'b00, 12'h700);
        // Write full word first
        write_data(2'b00, 12'h070, 16'hFFFF, 2'b00, 1'b0);
        // Now write with low byte masked (DQM[0]=1)
        write_data(2'b00, 12'h070, 16'hAA00, 2'b01, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h700);
        // Expected: high byte = AA, low byte = FF (unchanged)
        read_verify(2'b00, 12'h070, 16'hAAFF, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write high byte masked
    task automatic test_write_high_byte_masked();
        $display("Test: write_high_byte_masked");
        activate_bank(2'b01, 12'h800);
        write_data(2'b01, 12'h080, 16'hFFFF, 2'b00, 1'b0);
        // Write with high byte masked (DQM[1]=1)
        write_data(2'b01, 12'h080, 16'h00BB, 2'b10, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h800);
        // Expected: high byte = FF (unchanged), low byte = BB
        read_verify(2'b01, 12'h080, 16'hFFBB, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write both bytes masked
    task automatic test_write_both_bytes_masked();
        $display("Test: write_both_bytes_masked");
        activate_bank(2'b10, 12'h900);
        write_data(2'b10, 12'h090, 16'h1234, 2'b00, 1'b0);
        // Write with both bytes masked (DQM=2'b11)
        write_data(2'b10, 12'h090, 16'hFFFF, 2'b11, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'h900);
        // Expected: unchanged (1234)
        read_verify(2'b10, 12'h090, 16'h1234, 2'b00, 1'b0);
        precharge_bank(2'b10);
    endtask

    // Test: write transfer bank0 (write to same bank, different columns)
    task automatic test_write_transfer_bank0();
        $display("Test: write_transfer_bank0");
        activate_bank(2'b00, 12'hA00);
        write_data(2'b00, 12'h0A0, 16'h1111, 2'b00, 1'b0);
        write_data(2'b00, 12'h0A1, 16'h2222, 2'b00, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'hA00);
        read_verify(2'b00, 12'h0A0, 16'h1111, 2'b00, 1'b0);
        read_verify(2'b00, 12'h0A1, 16'h2222, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write transfer bank1
    task automatic test_write_transfer_bank1();
        $display("Test: write_transfer_bank1");
        activate_bank(2'b01, 12'hB00);
        write_data(2'b01, 12'h0B0, 16'h3333, 2'b00, 1'b0);
        write_data(2'b01, 12'h0B1, 16'h4444, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'hB00);
        read_verify(2'b01, 12'h0B0, 16'h3333, 2'b00, 1'b0);
        read_verify(2'b01, 12'h0B1, 16'h4444, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write transfer bank2
    task automatic test_write_transfer_bank2();
        $display("Test: write_transfer_bank2");
        activate_bank(2'b10, 12'hC00);
        write_data(2'b10, 12'h0C0, 16'h5555, 2'b00, 1'b0);
        write_data(2'b10, 12'h0C1, 16'h6666, 2'b00, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'hC00);
        read_verify(2'b10, 12'h0C0, 16'h5555, 2'b00, 1'b0);
        read_verify(2'b10, 12'h0C1, 16'h6666, 2'b00, 1'b0);
        precharge_bank(2'b10);
    endtask

    // Test: write transfer bank3
    task automatic test_write_transfer_bank3();
        $display("Test: write_transfer_bank3");
        activate_bank(2'b11, 12'hD00);
        write_data(2'b11, 12'h0D0, 16'h7777, 2'b00, 1'b0);
        write_data(2'b11, 12'h0D1, 16'h8888, 2'b00, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b11, 12'hD00);
        read_verify(2'b11, 12'h0D0, 16'h7777, 2'b00, 1'b0);
        read_verify(2'b11, 12'h0D1, 16'h8888, 2'b00, 1'b0);
        precharge_bank(2'b11);
    endtask

    // Test: write command pipelining (multiple writes in sequence, BL=1)
    task automatic test_write_command_pipelining();
        integer i;
        $display("Test: write_command_pipelining");
        activate_bank(2'b00, 12'hE00);

        // Issue three separate write commands back-to-back
        // Write 1: col 0x0E0, data 0xAAAA
        send_cmd(CMD_WRITE, 12'h0E0, 2'b00, 2'b00);
        wait_cycles(1);
        Dq_drive_en = 1'b1;
        Dq_drive = 16'hAAAA;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;
        exp_mem[0][12'h0E0] = 16'hAAAA;
        exp_byte_valid[0][12'h0E0][0] = 1'b1;
        exp_byte_valid[0][12'h0E0][1] = 1'b1;

        // Write 2: col 0x0E1, data 0xBBBB
        send_cmd(CMD_WRITE, 12'h0E1, 2'b00, 2'b00);
        wait_cycles(1);
        Dq_drive_en = 1'b1;
        Dq_drive = 16'hBBBB;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;
        exp_mem[0][12'h0E1] = 16'hBBBB;
        exp_byte_valid[0][12'h0E1][0] = 1'b1;
        exp_byte_valid[0][12'h0E1][1] = 1'b1;

        // Write 3: col 0x0E2, data 0xCCCC
        send_cmd(CMD_WRITE, 12'h0E2, 2'b00, 2'b00);
        wait_cycles(1);
        Dq_drive_en = 1'b1;
        Dq_drive = 16'hCCCC;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;
        exp_mem[0][12'h0E2] = 16'hCCCC;
        exp_byte_valid[0][12'h0E2][0] = 1'b1;
        exp_byte_valid[0][12'h0E2][1] = 1'b1;

        // Wait for write recovery
        wait_cycles(3);
        precharge_bank(2'b00);

        // Verify
        activate_bank(2'b00, 12'hE00);
        read_verify(2'b00, 12'h0E0, 16'hAAAA, 2'b00, 1'b0);
        read_verify(2'b00, 12'h0E1, 16'hBBBB, 2'b00, 1'b0);
        read_verify(2'b00, 12'h0E2, 16'hCCCC, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 0;
        Addr = 0;
        Ba = 0;
        Dq_drive_en = 0;
        Dq_drive = 0;

        wait_cycles(5);
        init_dut();

        // Run all tests
        test_write_bank0_unmasked();
        test_write_bank1_unmasked();
        test_write_bank2_unmasked();
        test_write_bank3_unmasked();
        test_write_with_auto_precharge();
        test_write_without_auto_precharge();
        test_write_low_byte_masked();
        test_write_high_byte_masked();
        test_write_both_bytes_masked();
        test_write_transfer_bank0();
        test_write_transfer_bank1();
        test_write_transfer_bank2();
        test_write_transfer_bank3();
        test_write_command_pipelining();

        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
