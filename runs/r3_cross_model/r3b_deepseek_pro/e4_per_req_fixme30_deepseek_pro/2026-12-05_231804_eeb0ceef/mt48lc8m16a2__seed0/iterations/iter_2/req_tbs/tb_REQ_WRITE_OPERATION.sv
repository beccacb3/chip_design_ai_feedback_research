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
    reg                  Dq_oe;  // output enable for Dq
    wire [DATA_BITS-1:0] Dq_read;

    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};
    assign Dq_read = Dq;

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
    always #5 Clk = ~Clk;  // 100 MHz clock

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP         = 4'b0111,
        CMD_ACTIVATE    = 4'b0011,
        CMD_READ        = 4'b0101,
        CMD_WRITE       = 4'b0100,
        CMD_PRECHARGE   = 4'b0010,
        CMD_AUTO_REFRESH= 4'b0001,
        CMD_LOAD_MODE   = 4'b0000
    } cmd_t;

    // Mode register values
    localparam MODE_CAS_LATENCY_2 = 12'b0010_0000_0000;
    localparam MODE_CAS_LATENCY_3 = 12'b0011_0000_0000;
    localparam MODE_BURST_LENGTH_1 = 12'b0000_0000_0000;
    localparam MODE_BURST_LENGTH_2 = 12'b0000_0000_0001;
    localparam MODE_BURST_LENGTH_4 = 12'b0000_0000_0010;
    localparam MODE_BURST_LENGTH_8 = 12'b0000_0000_0011;

    // Timing parameters (in clock cycles at 100MHz = 10ns period)
    localparam T_RCD = 2;  // tRCD = 20ns -> 2 cycles
    localparam T_RP  = 2;  // tRP  = 20ns -> 2 cycles
    localparam T_MRD = 2;  // tMRD = 2 cycles
    localparam T_RAS = 5;  // tRAS = 44ns -> 5 cycles
    localparam T_RC  = 7;  // tRC  = 66ns -> 7 cycles
    localparam T_WR  = 2;  // tWR  = 2 cycles (write recovery)
    localparam CAS_LATENCY = 2;  // We'll use CL=2

    // Task to issue a command
    task issue_cmd(input cmd_t cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input cke_val);
        begin
            @(negedge Clk);
            Cke   <= cke_val;
            Cs_n  <= cmd[3];
            Ras_n <= cmd[2];
            Cas_n <= cmd[1];
            We_n  <= cmd[0];
            Addr  <= addr;
            Ba    <= bank;
            Dq_oe <= 1'b0;
            Dqm   <= 2'b00;
        end
    endtask

    // Task to issue NOP
    task nop(input int cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(negedge Clk);
                Cke   <= 1'b1;
                Cs_n  <= 1'b1;
                Ras_n <= 1'b1;
                Cas_n <= 1'b1;
                We_n  <= 1'b1;
                Dq_oe <= 1'b0;
                Dqm   <= 2'b00;
            end
        end
    endtask

    // Task to initialize the SDRAM
    task init_sdram;
        integer b, i;
        begin
            // Power-up sequence
            @(negedge Clk);
            Cke   <= 1'b0;
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Dq_oe <= 1'b0;
            Dqm   <= 2'b00;
            Addr  <= 12'h000;
            Ba    <= 2'b00;

            // Wait 200us (20000 cycles at 100MHz) - simplified to 100 cycles for simulation
            repeat (100) @(negedge Clk);

            // Assert CKE
            @(negedge Clk);
            Cke <= 1'b1;

            // Precharge all banks
            issue_cmd(CMD_PRECHARGE, 12'b0100_0000_0000, 2'b00, 1'b1);  // A10=1 for all banks
            nop(T_RP);

            // Auto refresh (2 cycles)
            issue_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 1'b1);
            nop(T_RC);
            issue_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 1'b1);
            nop(T_RC);

            // Load mode register: CL=2, BL=1
            issue_cmd(CMD_LOAD_MODE, MODE_CAS_LATENCY_2 | MODE_BURST_LENGTH_1, 2'b00, 1'b1);
            nop(T_MRD);

            // Initialize expected memory to unknown
            for (b = 0; b < 4; b = b + 1) begin
                for (i = 0; i <= MEM_SIZES; i = i + 1) begin
                    exp_mem[b][i] = 16'hXXXX;
                end
            end
        end
    endtask

    // Task to activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            issue_cmd(CMD_ACTIVATE, row, bank, 1'b1);
            nop(T_RCD);
        end
    endtask

    // Task to write data with DQM control
    task write_data(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] data,
        input [1:0] dqm_val,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        begin
            addr_val = col_addr;
            if (auto_precharge)
                addr_val[10] = 1'b1;

            // Issue write command
            @(negedge Clk);
            Cke   <= 1'b1;
            Cs_n  <= 1'b0;
            Ras_n <= 1'b1;
            Cas_n <= 1'b0;
            We_n  <= 1'b0;
            Addr  <= addr_val;
            Ba    <= bank;
            Dqm   <= dqm_val;
            Dq_oe <= 1'b1;
            Dq_drive <= data;

            // Data is latched on the next positive edge after the write command
            @(negedge Clk);
            // Hold data for one cycle (BL=1)
            Dq_oe <= 1'b0;
            Dqm   <= 2'b00;
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;

            // Write recovery time
            nop(T_WR);
        end
    endtask

    // Task to read data and verify
    task read_and_verify(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] expected_data,
        input [1:0] dqm_val,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        reg [DATA_BITS-1:0] read_data;
        begin
            addr_val = col_addr;
            if (auto_precharge)
                addr_val[10] = 1'b1;

            // Issue read command
            @(negedge Clk);
            Cke   <= 1'b1;
            Cs_n  <= 1'b0;
            Ras_n <= 1'b1;
            Cas_n <= 1'b0;
            We_n  <= 1'b1;
            Addr  <= addr_val;
            Ba    <= bank;
            Dqm   <= dqm_val;
            Dq_oe <= 1'b0;

            // Wait for CAS latency
            repeat (CAS_LATENCY) @(negedge Clk);

            // Sample data
            read_data = Dq_read;

            // Wait one more cycle to complete read
            @(negedge Clk);
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;

            // Verify
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read mismatch: Bank=%0d, Col=0x%03X, Expected=0x%04X, Got=0x%04X",
                       bank, col_addr, expected_data, read_data);
            end

            // Wait for precharge if auto-precharge was used
            if (auto_precharge)
                nop(T_RP);
        end
    endtask

    // Task to precharge a bank
    task precharge_bank(input [1:0] bank);
        begin
            issue_cmd(CMD_PRECHARGE, {1'b0, 11'b000_0000_0000}, bank, 1'b1);
            nop(T_RP);
        end
    endtask

    // Task to update expected memory after write
    task update_exp_mem(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] data,
        input [1:0] dqm_val
    );
        reg [DATA_BITS-1:0] old_data;
        begin
            old_data = exp_mem[bank][col_addr];
            if (old_data === 16'hXXXX)
                old_data = 16'h0000;

            if (dqm_val[0] == 1'b0)
                old_data[7:0] = data[7:0];
            if (dqm_val[1] == 1'b0)
                old_data[15:8] = data[15:8];

            exp_mem[bank][col_addr] = old_data;
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        reg [ADDR_BITS-1:0] col_tmp;
        reg [DATA_BITS-1:0] data_tmp;

        // Initialize
        Clk = 0;
        Dq_oe = 1'b0;
        Dq_drive = 16'h0000;
        Cke = 1'b0;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;

        // Initialize SDRAM
        init_sdram();

        $display("INFO: Starting REQ_WRITE_OPERATION tests...");

        // Test 1: write_bank0 - Basic write to bank 0
        $display("Test 1: write_bank0");
        begin
            activate_bank(2'b00, 12'h100);
            write_data(2'b00, 12'h050, 16'hABCD, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h050, 16'hABCD, 2'b00);
            read_and_verify(2'b00, 12'h050, 16'hABCD, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 2: write_bank1 - Basic write to bank 1
        $display("Test 2: write_bank1");
        begin
            activate_bank(2'b01, 12'h200);
            write_data(2'b01, 12'h080, 16'h1234, 2'b00, 1'b0);
            update_exp_mem(2'b01, 12'h080, 16'h1234, 2'b00);
            read_and_verify(2'b01, 12'h080, 16'h1234, 2'b00, 1'b0);
            precharge_bank(2'b01);
        end

        // Test 3: write_bank2 - Basic write to bank 2
        $display("Test 3: write_bank2");
        begin
            activate_bank(2'b10, 12'h300);
            write_data(2'b10, 12'h0A0, 16'h5678, 2'b00, 1'b0);
            update_exp_mem(2'b10, 12'h0A0, 16'h5678, 2'b00);
            read_and_verify(2'b10, 12'h0A0, 16'h5678, 2'b00, 1'b0);
            precharge_bank(2'b10);
        end

        // Test 4: write_bank3 - Basic write to bank 3
        $display("Test 4: write_bank3");
        begin
            activate_bank(2'b11, 12'h400);
            write_data(2'b11, 12'h0C0, 16'h9ABC, 2'b00, 1'b0);
            update_exp_mem(2'b11, 12'h0C0, 16'h9ABC, 2'b00);
            read_and_verify(2'b11, 12'h0C0, 16'h9ABC, 2'b00, 1'b0);
            precharge_bank(2'b11);
        end

        // Test 5: write_without_auto_precharge - Verify no auto-precharge
        $display("Test 5: write_without_auto_precharge");
        begin
            activate_bank(2'b00, 12'h110);
            write_data(2'b00, 12'h010, 16'hDEAD, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h010, 16'hDEAD, 2'b00);
            // Bank should still be active, do another write
            write_data(2'b00, 12'h020, 16'hBEEF, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h020, 16'hBEEF, 2'b00);
            read_and_verify(2'b00, 12'h010, 16'hDEAD, 2'b00, 1'b0);
            read_and_verify(2'b00, 12'h020, 16'hBEEF, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 6: write_with_auto_precharge - Verify auto-precharge
        $display("Test 6: write_with_auto_precharge");
        begin
            activate_bank(2'b00, 12'h120);
            write_data(2'b00, 12'h030, 16'hCAFE, 2'b00, 1'b1);
            update_exp_mem(2'b00, 12'h030, 16'hCAFE, 2'b00);
            // Wait for auto-precharge to complete
            nop(T_RP);
            // Reactivate and read to verify
            activate_bank(2'b00, 12'h120);
            read_and_verify(2'b00, 12'h030, 16'hCAFE, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 7: write_unmasked - Both bytes written
        $display("Test 7: write_unmasked");
        begin
            activate_bank(2'b00, 12'h130);
            write_data(2'b00, 12'h040, 16'hFFFF, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h040, 16'hFFFF, 2'b00);
            read_and_verify(2'b00, 12'h040, 16'hFFFF, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 8: write_low_byte_masked - Only high byte written
        $display("Test 8: write_low_byte_masked");
        begin
            activate_bank(2'b00, 12'h140);
            // First write known data
            write_data(2'b00, 12'h050, 16'hAAAA, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h050, 16'hAAAA, 2'b00);
            // Now write with low byte masked (DQM[0]=1)
            write_data(2'b00, 12'h050, 16'hBBBB, 2'b01, 1'b0);
            update_exp_mem(2'b00, 12'h050, 16'hBBBB, 2'b01);
            // Expected: high byte = BB, low byte = AA (unchanged)
            read_and_verify(2'b00, 12'h050, 16'hBBAA, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 9: write_high_byte_masked - Only low byte written
        $display("Test 9: write_high_byte_masked");
        begin
            activate_bank(2'b00, 12'h150);
            // First write known data
            write_data(2'b00, 12'h060, 16'hCCCC, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h060, 16'hCCCC, 2'b00);
            // Now write with high byte masked (DQM[1]=1)
            write_data(2'b00, 12'h060, 16'hDDDD, 2'b10, 1'b0);
            update_exp_mem(2'b00, 12'h060, 16'hDDDD, 2'b10);
            // Expected: high byte = CC (unchanged), low byte = DD
            read_and_verify(2'b00, 12'h060, 16'hCCDD, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 10: write_both_bytes_masked - No bytes written
        $display("Test 10: write_both_bytes_masked");
        begin
            activate_bank(2'b00, 12'h160);
            // First write known data
            write_data(2'b00, 12'h070, 16'hEEEE, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h070, 16'hEEEE, 2'b00);
            // Now write with both bytes masked (DQM=2'b11)
            write_data(2'b00, 12'h070, 16'h0000, 2'b11, 1'b0);
            update_exp_mem(2'b00, 12'h070, 16'h0000, 2'b11);
            // Expected: data unchanged (EEEE)
            read_and_verify(2'b00, 12'h070, 16'hEEEE, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 11: write_transfer_bank0 - Write to multiple columns in bank 0
        $display("Test 11: write_transfer_bank0");
        begin
            activate_bank(2'b00, 12'h170);
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h080 + {10'd0, i[1:0]};
                data_tmp = 16'hA000 + {14'd0, i[1:0]};
                write_data(2'b00, col_tmp, data_tmp, 2'b00, 1'b0);
                update_exp_mem(2'b00, col_tmp, data_tmp, 2'b00);
            end
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h080 + {10'd0, i[1:0]};
                data_tmp = 16'hA000 + {14'd0, i[1:0]};
                read_and_verify(2'b00, col_tmp, data_tmp, 2'b00, 1'b0);
            end
            precharge_bank(2'b00);
        end

        // Test 12: write_transfer_bank1 - Write to multiple columns in bank 1
        $display("Test 12: write_transfer_bank1");
        begin
            activate_bank(2'b01, 12'h180);
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h090 + {10'd0, i[1:0]};
                data_tmp = 16'hB000 + {14'd0, i[1:0]};
                write_data(2'b01, col_tmp, data_tmp, 2'b00, 1'b0);
                update_exp_mem(2'b01, col_tmp, data_tmp, 2'b00);
            end
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h090 + {10'd0, i[1:0]};
                data_tmp = 16'hB000 + {14'd0, i[1:0]};
                read_and_verify(2'b01, col_tmp, data_tmp, 2'b00, 1'b0);
            end
            precharge_bank(2'b01);
        end

        // Test 13: write_transfer_bank2 - Write to multiple columns in bank 2
        $display("Test 13: write_transfer_bank2");
        begin
            activate_bank(2'b10, 12'h190);
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h0A0 + {10'd0, i[1:0]};
                data_tmp = 16'hC000 + {14'd0, i[1:0]};
                write_data(2'b10, col_tmp, data_tmp, 2'b00, 1'b0);
                update_exp_mem(2'b10, col_tmp, data_tmp, 2'b00);
            end
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h0A0 + {10'd0, i[1:0]};
                data_tmp = 16'hC000 + {14'd0, i[1:0]};
                read_and_verify(2'b10, col_tmp, data_tmp, 2'b00, 1'b0);
            end
            precharge_bank(2'b10);
        end

        // Test 14: write_transfer_bank3 - Write to multiple columns in bank 3
        $display("Test 14: write_transfer_bank3");
        begin
            activate_bank(2'b11, 12'h1A0);
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h0B0 + {10'd0, i[1:0]};
                data_tmp = 16'hD000 + {14'd0, i[1:0]};
                write_data(2'b11, col_tmp, data_tmp, 2'b00, 1'b0);
                update_exp_mem(2'b11, col_tmp, data_tmp, 2'b00);
            end
            for (i = 0; i < 4; i = i + 1) begin
                col_tmp = 12'h0B0 + {10'd0, i[1:0]};
                data_tmp = 16'hD000 + {14'd0, i[1:0]};
                read_and_verify(2'b11, col_tmp, data_tmp, 2'b00, 1'b0);
            end
            precharge_bank(2'b11);
        end

        // Test 15: write_command - Verify write command pipelining
        $display("Test 15: write_command - Pipelining test");
        begin
            activate_bank(2'b00, 12'h1B0);
            // Issue multiple writes back-to-back
            @(negedge Clk);
            Cke   <= 1'b1;
            Cs_n  <= 1'b0;
            Ras_n <= 1'b1;
            Cas_n <= 1'b0;
            We_n  <= 1'b0;
            Addr  <= 12'h100;
            Ba    <= 2'b00;
            Dqm   <= 2'b00;
            Dq_oe <= 1'b1;
            Dq_drive <= 16'h1111;

            @(negedge Clk);
            Dq_drive <= 16'h2222;
            Addr  <= 12'h101;

            @(negedge Clk);
            Dq_drive <= 16'h3333;
            Addr  <= 12'h102;
            Dq_oe <= 1'b0;
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;

            update_exp_mem(2'b00, 12'h100, 16'h1111, 2'b00);
            update_exp_mem(2'b00, 12'h101, 16'h2222, 2'b00);
            update_exp_mem(2'b00, 12'h102, 16'h3333, 2'b00);

            nop(T_WR);

            read_and_verify(2'b00, 12'h100, 16'h1111, 2'b00, 1'b0);
            read_and_verify(2'b00, 12'h101, 16'h2222, 2'b00, 1'b0);
            read_and_verify(2'b00, 12'h102, 16'h3333, 2'b00, 1'b0);
            precharge_bank(2'b00);
        end

        // Test 16: Write with auto-precharge and verify bank becomes idle
        $display("Test 16: write_with_auto_precharge - Bank idle verification");
        begin
            activate_bank(2'b01, 12'h1C0);
            write_data(2'b01, 12'h110, 16'hF00D, 2'b00, 1'b1);
            update_exp_mem(2'b01, 12'h110, 16'hF00D, 2'b00);
            // Wait for auto-precharge
            nop(T_RP + 2);
            // Reactivate and verify
            activate_bank(2'b01, 12'h1C0);
            read_and_verify(2'b01, 12'h110, 16'hF00D, 2'b00, 1'b0);
            precharge_bank(2'b01);
        end

        // Test 17: Cross-bank write isolation
        $display("Test 17: Cross-bank write isolation");
        begin
            // Activate bank 0 and bank 1
            activate_bank(2'b00, 12'h1D0);
            activate_bank(2'b01, 12'h1E0);

            // Write to bank 0
            write_data(2'b00, 12'h120, 16'hBANK0, 2'b00, 1'b0);
            update_exp_mem(2'b00, 12'h120, 16'hBANK0, 2'b00);

            // Write to bank 1
            write_data(2'b01, 12'h130, 16'hBANK1, 2'b00, 1'b0);
            update_exp_mem(2'b01, 12'h130, 16'hBANK1, 2'b00);

            // Verify bank 0
            read_and_verify(2'b00, 12'h120, 16'hBANK0, 2'b00, 1'b0);
            // Verify bank 1
            read_and_verify(2'b01, 12'h130, 16'hBANK1, 2'b00, 1'b0);

            precharge_bank(2'b00);
            precharge_bank(2'b01);
        end

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Simulation timeout");
    end

endmodule
