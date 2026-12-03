`timescale 1ns/1ps

module raminfr_tb;

    reg clk = 0;
    reg we = 0;
    reg [3:0] a = 0;
    reg [3:0] dpra = 0;
    reg [7:0] di = 0;
    wire [7:0] dpo;

    reg [7:0] expected [0:15];

    integer i;
    integer checks = 0;

    raminfr dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    task check_read;
        input [3:0] address;
        begin
            dpra = address;
            #1;

            checks = checks + 1;

            if (dpo !== expected[address])
                $fatal(1,
                    "FAIL: address=%0d expected=%h actual=%h",
                    address, expected[address], dpo);
        end
    endtask

    task write_word;
        input [3:0] address;
        input [7:0] value;
        begin
            clk = 0;
            we = 1;
            a = address;
            di = value;
            #2;

            clk = 1;
            expected[address] = value;
            #2;

            check_read(address);

            clk = 0;
            we = 0;
            #2;
        end
    endtask

    initial begin

        // Initialize every memory location through the DUT.
        for (i = 0; i < 16; i = i + 1)
            write_word(i, i * 17);

        // Verify address isolation and stored values.
        for (i = 0; i < 16; i = i + 1)
            check_read(i);

        // Boundary addresses and overwrite behavior.
        write_word(0, 8'hA5);
        write_word(15, 8'h5A);
        write_word(7, 8'h00);
        write_word(8, 8'hFF);

        // Disabled writes must preserve stored contents.
        clk = 0;
        we = 0;
        a = 0;
        di = 8'hFF;
        #2;

        clk = 1;
        #2;
        check_read(0);

        clk = 0;
        a = 15;
        di = 8'h00;
        #2;

        clk = 1;
        #2;
        check_read(15);

        // Asynchronous reads while clock is high.
        we = 0;

        for (i = 15; i >= 0; i = i - 1)
            check_read(i);

        // Asynchronous reads while clock is low.
        clk = 0;
        #2;

        for (i = 0; i < 16; i = i + 1)
            check_read(i);

        // Enabled write must not occur before rising edge.
        we = 1;
        a = 3;
        di = 8'hC7;
        #2;
        check_read(3);

        // Read and write addresses are independent.
        dpra = 12;
        #2;

        clk = 1;
        expected[3] = 8'hC7;
        #2;

        check_read(12);
        check_read(3);

        // Changing data while clock is high must not write.
        di = 8'h39;
        #2;
        check_read(3);

        // Falling edge must not write.
        clk = 0;
        #2;
        check_read(3);

        // The next rising edge performs the enabled write.
        clk = 1;
        expected[3] = 8'h39;
        #2;
        check_read(3);

        // Disable writes and verify complete memory contents.
        we = 0;
        clk = 0;
        #2;

        for (i = 0; i < 16; i = i + 1)
            check_read(i);

        $display("PASS: raminfr reference testbench (%0d checks)",
                 checks);

        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "TIMEOUT: raminfr reference testbench");
    end

endmodule
