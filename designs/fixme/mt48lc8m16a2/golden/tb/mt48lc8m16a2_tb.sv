`timescale 1ns/1ps

module mt48lc8m16a2_tb;

    reg Clk = 0;
    always #20 Clk = ~Clk;

    reg Cke = 1;
    reg Cs_n = 1;
    reg Ras_n = 1;
    reg Cas_n = 1;
    reg We_n = 1;

    reg [11:0] Addr = 0;
    reg [1:0] Ba = 0;
    reg [1:0] Dqm = 0;

    wire [15:0] Dq;

    reg drive_data = 0;
    reg [15:0] write_data = 0;

    assign Dq = drive_data ? write_data : 16'hzzzz;

    localparam [3:0]
        CMD_NOP   = 4'b0111,
        CMD_ACT   = 4'b0011,
        CMD_READ  = 4'b0101,
        CMD_WRITE = 4'b0100,
        CMD_PRE   = 4'b0010,
        CMD_REF   = 4'b0001,
        CMD_MODE  = 4'b0000,
        CMD_BST   = 4'b0110,
        CMD_DES   = 4'b1111;

    integer checks = 0;
    integer bank, col, i;

    reg [15:0] expected [0:3][0:7];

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

    task command(
        input [3:0] cmd,
        input [1:0] bank_address,
        input [11:0] address,
        input [1:0] mask,
        input bit drive,
        input [15:0] data
    );
        begin
            @(negedge Clk);

            {Cs_n,Ras_n,Cas_n,We_n} = cmd;
            Ba = bank_address;
            Addr = address;
            Dqm = mask;
            drive_data = drive;
            write_data = data;

            @(posedge Clk);
            #10;
        end
    endtask

    task idle(input integer cycles);
        begin
            repeat (cycles)
                command(CMD_NOP,0,0,0,0,0);
        end
    endtask

    task check_bus(
        input [15:0] wanted,
        input string label
    );
        begin
            checks = checks + 1;

            if (Dq !== wanted)
                $fatal(1,
                    "FAIL: %s expected=%h actual=%h",
                    label,wanted,Dq);
        end
    endtask

    task precharge_all;
        begin
            command(CMD_PRE,0,12'h400,0,0,0);
            idle(4);
        end
    endtask

    task precharge_bank(input [1:0] b);
        begin
            command(CMD_PRE,b,0,0,0,0);
            idle(4);
        end
    endtask

    task activate(
        input [1:0] b,
        input [11:0] row_address
    );
        begin
            command(CMD_ACT,b,row_address,0,0,0);
            idle(3);
        end
    endtask

    task load_mode(input [11:0] mode);
        begin
            precharge_all();
            command(CMD_MODE,0,mode,0,0,0);
            idle(4);
        end
    endtask

    task write_word(
        input [1:0] b,
        input [8:0] column,
        input [15:0] value,
        input [1:0] mask
    );
        begin
            command(
                CMD_WRITE,b,{3'b000,column},
                mask,1,value
            );

            idle(3);
        end
    endtask

    task read_word(
        input [1:0] b,
        input [8:0] column,
        input [15:0] wanted,
        input integer latency
    );
        begin
            command(
                CMD_READ,b,{3'b000,column},
                0,0,0
            );

            idle(latency-1);

            check_bus(wanted,"single-word read");

            idle(3);

            check_bus(16'hzzzz,"read bus released");
        end
    endtask

    task refresh_memory;
        begin
            precharge_all();

            command(CMD_REF,0,0,0,0,0);
            idle(4);

            command(CMD_REF,0,0,0,0,0);
            idle(4);
        end
    endtask

    initial begin
        // Initialization with stable clock and CKE.
        #200000;

        idle(5);

        precharge_all();
        refresh_memory();

        // Burst length 1, sequential, CAS latency 2.
        load_mode(12'h020);

        check_bus(16'hzzzz,"initialized bus");

        // Distinct data across all four banks.
        for (bank = 0; bank < 4; bank = bank + 1) begin

            activate(bank,12'h001);

            for (col = 0; col < 8; col = col + 1) begin

                expected[bank][col] =
                    16'h1000 + bank*16'h100 + col*17;

                write_word(
                    bank,col,expected[bank][col],0
                );
            end

            for (col = 0; col < 8; col = col + 1)
                read_word(
                    bank,col,expected[bank][col],2
                );

            precharge_bank(bank);
        end

        // Verify bank isolation and retention after refresh.
        refresh_memory();

        for (bank = 0; bank < 4; bank = bank + 1) begin

            activate(bank,12'h001);

            for (col = 0; col < 8; col = col + 1)
                read_word(
                    bank,col,expected[bank][col],2
                );

            precharge_bank(bank);
        end

        // Byte-mask behavior.
        activate(0,12'h002);

        write_word(0,0,16'ha55a,2'b00);
        read_word(0,0,16'ha55a,2);

        // Preserve low byte.
        write_word(0,0,16'h1234,2'b01);
        read_word(0,0,16'h125a,2);

        // Preserve high byte.
        write_word(0,0,16'h5678,2'b10);
        read_word(0,0,16'h1278,2);

        // Preserve both bytes.
        write_word(0,0,16'hffff,2'b11);
        read_word(0,0,16'h1278,2);

        precharge_bank(0);

        // Same column in a different row.
        activate(0,12'h003);

        write_word(0,0,16'hbeef,0);
        read_word(0,0,16'hbeef,2);

        precharge_bank(0);

        activate(0,12'h002);
        read_word(0,0,16'h1278,2);
        precharge_bank(0);

        // Burst length 4, sequential, CAS latency 2.
        load_mode(12'h022);

        activate(1,12'h004);

        command(CMD_WRITE,1,0,0,1,16'h1111);
        command(CMD_NOP,1,0,0,1,16'h2222);
        command(CMD_NOP,1,0,0,1,16'h3333);
        command(CMD_NOP,1,0,0,1,16'h4444);

        idle(4);

        command(CMD_READ,1,0,0,0,0);
        idle(1);
        check_bus(16'h1111,"burst word 0");

        idle(1);
        check_bus(16'h2222,"burst word 1");

        idle(1);
        check_bus(16'h3333,"burst word 2");

        idle(1);
        check_bus(16'h4444,"burst word 3");

        idle(3);
        check_bus(16'hzzzz,"burst completed");

        precharge_bank(1);

        // Burst length 1, CAS latency 3.
        load_mode(12'h030);

        activate(2,12'h005);

        write_word(2,7,16'h0000,0);
        read_word(2,7,16'h0000,3);

        write_word(2,7,16'hffff,0);
        read_word(2,7,16'hffff,3);

        precharge_bank(2);

        // Deselect must not initiate a memory operation.
        command(CMD_DES,0,0,0,0,0);
        idle(4);

        check_bus(16'hzzzz,"deselected bus");

        // Confirm previously written data remains intact.
        load_mode(12'h020);

        activate(0,12'h001);

        for (col = 0; col < 8; col = col + 1)
            read_word(0,col,expected[0][col],2);

        precharge_all();

        $display(
            "PASS: mt48lc8m16a2 reference testbench (%0d checks)",
            checks
        );

        $finish;
    end

    initial begin
        #2000000;
        $fatal(1,"TIMEOUT: SDRAM reference");
    end

endmodule
