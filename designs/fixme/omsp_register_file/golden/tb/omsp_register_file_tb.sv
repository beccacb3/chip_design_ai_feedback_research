`timescale 1ns/1ps

module omsp_register_file_tb;

    reg mclk = 0;
    always #5 mclk = ~mclk;

    reg puc = 0;
    reg [3:0] alu_stat = 0;
    reg [3:0] alu_stat_wr = 0;
    reg inst_bw = 0;
    reg [15:0] inst_dest = 0;
    reg [15:0] inst_src = 0;
    reg [15:0] pc = 0;
    reg [15:0] reg_dest_val = 0;
    reg reg_dest_wr = 0;
    reg reg_pc_call = 0;
    reg [15:0] reg_sp_val = 0;
    reg reg_sp_wr = 0;
    reg reg_sr_wr = 0;
    reg reg_sr_clr = 0;
    reg reg_incr = 0;

    wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
    wire [15:0] pc_sw, reg_dest, reg_src;
    wire [3:0] status;

    integer checks = 0;
    integer i, j;
    reg [15:0] expected [0:15];

    omsp_register_file dut (
        .cpuoff(cpuoff),
        .gie(gie),
        .oscoff(oscoff),
        .pc_sw(pc_sw),
        .pc_sw_wr(pc_sw_wr),
        .reg_dest(reg_dest),
        .reg_src(reg_src),
        .scg1(scg1),
        .status(status),
        .alu_stat(alu_stat),
        .alu_stat_wr(alu_stat_wr),
        .inst_bw(inst_bw),
        .inst_dest(inst_dest),
        .inst_src(inst_src),
        .mclk(mclk),
        .pc(pc),
        .puc(puc),
        .reg_dest_val(reg_dest_val),
        .reg_dest_wr(reg_dest_wr),
        .reg_pc_call(reg_pc_call),
        .reg_sp_val(reg_sp_val),
        .reg_sp_wr(reg_sp_wr),
        .reg_sr_wr(reg_sr_wr),
        .reg_sr_clr(reg_sr_clr),
        .reg_incr(reg_incr)
    );

    task tick;
        begin
            @(posedge mclk);
            #1;
        end
    endtask

    task check16(
        input [15:0] actual,
        input [15:0] wanted,
        input string label
    );
        begin
            checks = checks + 1;
            if (actual !== wanted)
                $fatal(1,
                    "FAIL: %s expected=%h actual=%h",
                    label, wanted, actual);
        end
    endtask

    task clear_controls;
        begin
            reg_dest_wr = 0;
            reg_pc_call = 0;
            reg_sp_wr = 0;
            reg_sr_wr = 0;
            reg_sr_clr = 0;
            reg_incr = 0;
            alu_stat_wr = 0;
        end
    endtask

    task write_register(
        input integer index,
        input [15:0] value,
        input bit byte_mode
    );
        begin
            @(negedge mclk);
            clear_controls();
            inst_dest = 16'h0001 << index;
            inst_bw = byte_mode;
            reg_dest_val = value;
            reg_dest_wr = 1;
            tick();
            @(negedge mclk);
            clear_controls();
        end
    endtask

    task read_register(
        input integer index,
        input [15:0] wanted
    );
        begin
            @(negedge mclk);
            clear_controls();
            inst_src = 16'h0001 << index;
            inst_dest = 16'h0001 << index;
            #1;
            check16(reg_src, wanted, "source register");
            check16(reg_dest, wanted, "destination register");
        end
    endtask

    task increment_register(
        input integer index,
        input bit byte_mode
    );
        begin
            @(negedge mclk);
            clear_controls();
            inst_src = 16'h0001 << index;
            inst_bw = byte_mode;
            reg_incr = 1;
            tick();
            @(negedge mclk);
            clear_controls();
        end
    endtask

    initial begin
        // Asynchronous reset.
        #2 puc = 1;
        tick();
        @(negedge mclk);
        puc = 0;

        for (i = 1; i < 16; i = i + 1)
            read_register(i, 16'h0000);

        // Program counter is supplied externally.
        @(negedge mclk);
        pc = 16'h2468;
        read_register(0, 16'h2468);

        // Distinct word writes to all general registers.
        for (i = 3; i < 16; i = i + 1) begin
            expected[i] = 16'h8100 + i * 17;
            write_register(i, expected[i], 0);
        end

        for (i = 3; i < 16; i = i + 1)
            read_register(i, expected[i]);

        // Independent source and destination selection.
        for (i = 3; i < 16; i = i + 1) begin
            for (j = 3; j < 16; j = j + 1) begin
                @(negedge mclk);
                inst_src = 16'h0001 << i;
                inst_dest = 16'h0001 << j;
                #1;
                check16(reg_src, expected[i], "independent source");
                check16(reg_dest, expected[j], "independent destination");
            end
        end

        // Word increment.
        for (i = 3; i < 16; i = i + 1) begin
            increment_register(i, 0);
            expected[i] = expected[i] + 2;
            read_register(i, expected[i]);
        end

        // Byte write zero-extension and byte increment.
        for (i = 3; i < 16; i = i + 1) begin
            write_register(i, 16'hab00 + i, 1);
            expected[i] = i;
            read_register(i, expected[i]);

            increment_register(i, 1);
            expected[i] = expected[i] + 1;
            read_register(i, expected[i]);
        end

        // Increment wraparound.
        write_register(4, 16'hfffe, 0);
        increment_register(4, 0);
        read_register(4, 16'h0000);

        write_register(5, 16'hffff, 0);
        increment_register(5, 1);
        read_register(5, 16'h0000);

        // Stack pointer alignment.
        write_register(1, 16'h1235, 0);
        read_register(1, 16'h1234);

        @(negedge mclk);
        reg_sp_val = 16'habcd;
        reg_sp_wr = 1;
        tick();
        @(negedge mclk);
        clear_controls();
        read_register(1, 16'habcc);

        increment_register(1, 0);
        read_register(1, 16'habce);

        increment_register(1, 1);
        read_register(1, 16'habce);

        // Destination write has priority over increment.
        @(negedge mclk);
        inst_dest = 16'h0040;
        inst_src = 16'h0040;
        inst_bw = 0;
        reg_dest_val = 16'h9876;
        reg_dest_wr = 1;
        reg_incr = 1;
        tick();
        @(negedge mclk);
        clear_controls();
        read_register(6, 16'h9876);

        // Status register masks reserved upper bits.
        write_register(2, 16'hffff, 0);
        read_register(2, 16'h01ff);

        check16({12'b0,status}, 16'h000f, "status flags");
        check16({12'b0,scg1,oscoff,cpuoff,gie},
                16'h000f, "control flags");

        // Selective ALU flag update.
        @(negedge mclk);
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0101;
        tick();
        @(negedge mclk);
        clear_controls();

        read_register(2, 16'h01fa);
        check16({12'b0,status}, 16'h000a, "masked ALU flags");

        // Dedicated status-register write.
        @(negedge mclk);
        inst_bw = 0;
        reg_dest_val = 16'h0109;
        reg_sr_wr = 1;
        tick();
        @(negedge mclk);
        clear_controls();

        read_register(2, 16'h0109);
        check16({12'b0,status}, 16'h0009, "direct status write");

        // Status clear.
        @(negedge mclk);
        reg_sr_clr = 1;
        tick();
        @(negedge mclk);
        clear_controls();
        read_register(2, 16'h0000);

        // Program-counter write forwarding.
        @(negedge mclk);
        inst_dest = 16'h0001;
        reg_dest_val = 16'hbeef;
        inst_bw = 0;
        reg_dest_wr = 1;
        #1;
        check16(pc_sw, 16'hbeef, "PC write data");
        check16({15'b0,pc_sw_wr}, 16'h0001, "PC write enable");

        inst_bw = 1;
        #1;
        check16(pc_sw, 16'h00ef, "PC byte write");

        reg_dest_wr = 0;
        reg_pc_call = 1;
        #1;
        check16({15'b0,pc_sw_wr}, 16'h0001, "PC call enable");

        clear_controls();
        #1;
        check16({15'b0,pc_sw_wr}, 16'h0000, "PC write disabled");

        // No selected register.
        inst_src = 0;
        inst_dest = 0;
        #1;
        check16(reg_src, 16'h0000, "no source selected");
        check16(reg_dest, 16'h0000, "no destination selected");

        // Reset after registers contain nonzero values.
        @(negedge mclk);
        puc = 1;
        #1;
        @(negedge mclk);
        puc = 0;

        for (i = 1; i < 16; i = i + 1)
            read_register(i, 16'h0000);

        $display(
            "PASS: omsp_register_file reference testbench (%0d checks)",
            checks
        );
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: register file reference");
    end

endmodule
