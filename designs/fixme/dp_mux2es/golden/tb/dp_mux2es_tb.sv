`timescale 1ns/1ps

module dp_mux2es_tb;

    reg in0;
    reg in1;
    reg sel;
    wire dout;

    integer i, j, k;
    integer checks = 0;

    dp_mux2es dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    task check_mux;
        input d0;
        input d1;
        input selection;
        input expected;
        begin
            in0 = d0;
            in1 = d1;
            sel = selection;

            #2;
            checks = checks + 1;

            if (dout !== expected)
                $fatal(1,
                    "FAIL: in0=%b in1=%b sel=%b expected=%b actual=%b",
                    in0, in1, sel, expected, dout);
        end
    endtask

    initial begin

        // Exhaust all binary input combinations.
        for (i = 0; i < 2; i = i + 1)
            for (j = 0; j < 2; j = j + 1)
                for (k = 0; k < 2; k = k + 1)
                    check_mux(i, j, k, k ? j : i);

        // Undefined selection with equal inputs.
        check_mux(0, 0, 1'bx, 0);
        check_mux(1, 1, 1'bx, 1);
        check_mux(0, 0, 1'bz, 0);
        check_mux(1, 1, 1'bz, 1);

        // Undefined selection with different inputs.
        check_mux(0, 1, 1'bx, 1'bx);
        check_mux(1, 0, 1'bx, 1'bx);
        check_mux(0, 1, 1'bz, 1'bx);
        check_mux(1, 0, 1'bz, 1'bx);

        // Changes to selected and unselected inputs.
        check_mux(0, 0, 0, 0);
        check_mux(0, 1, 0, 0);
        check_mux(1, 1, 0, 1);
        check_mux(1, 0, 1, 0);
        check_mux(0, 0, 1, 0);
        check_mux(0, 1, 1, 1);

        // Recovery from undefined selection.
        check_mux(0, 1, 1'bx, 1'bx);
        check_mux(0, 1, 0, 0);
        check_mux(0, 1, 1'bz, 1'bx);
        check_mux(0, 1, 1, 1);

        $display("PASS: dp_mux2es reference testbench (%0d checks)",
                 checks);
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "TIMEOUT: dp_mux2es reference testbench");
    end

endmodule
