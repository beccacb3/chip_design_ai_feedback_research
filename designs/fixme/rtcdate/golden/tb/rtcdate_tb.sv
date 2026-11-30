`timescale 1ns/1ps
module rtcdate_tb;
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 0;

    wire o_wb_ack, o_wb_stall;
    wire [31:0] o_wb_data;
    integer checks = 0;
    integer m, d, y, days;

    rtcdate dut (.*);

    always #5 i_clk = ~i_clk;

    task tick;
        begin
            @(posedge i_clk);
            #2;
        end
    endtask

    task check_date(input [31:0] expected);
        begin
            if (o_wb_data !== expected)
                $fatal(1,
                    "FAIL: date expected=%h actual=%h",
                    expected, o_wb_data);
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: unexpected bus stall");
            checks = checks + 1;
        end
    endtask

    task set_date(input [31:0] value);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = value;
            tick;
            if (o_wb_ack !== 1)
                $fatal(1, "FAIL: missing write ack");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            repeat (5) tick;
            if (o_wb_ack !== 0)
                $fatal(1, "FAIL: ack asserted without request");
        end
    endtask

    task next_day;
        begin
            @(negedge i_clk);
            i_ppd = 1;
            tick;
            @(negedge i_clk);
            i_ppd = 0;
            repeat (5) tick;
        end
    endtask

    function [7:0] bcd(input integer value);
        begin
            bcd = ((value / 10) << 4) | (value % 10);
        end
    endfunction

    initial begin
        repeat (5) tick;
        check_date(32'h20000101);

        // Independently calculated calendar for an entire leap year.
        set_date(32'h20240101);
        for (m = 1; m <= 12; m = m + 1) begin
            case (m)
                2: days = 29;
                4, 6, 9, 11: days = 30;
                default: days = 31;
            endcase

            for (d = 1; d <= days; d = d + 1) begin
                check_date({16'h2024, bcd(m), bcd(d)});
                next_day;
            end
        end
        check_date(32'h20250101);

        // Non-leap year and century rules.
        set_date(32'h20230228);
        next_day;
        check_date(32'h20230301);

        set_date(32'h19000228);
        next_day;
        check_date(32'h19000301);

        set_date(32'h20000228);
        next_day;
        check_date(32'h20000229);
        next_day;
        check_date(32'h20000301);

        set_date(32'h19991231);
        next_day;
        check_date(32'h20000101);

        // Selective writes using field-preservation masks.
        set_date(32'h20240615);
        set_date(32'hffffff20);
        check_date(32'h20240620);
        set_date(32'hffff07ff);
        check_date(32'h20240720);
        set_date(32'h2025ffff);
        check_date(32'h20250720);

        // Invalid BCD day and month correction.
        set_date(32'h20240000);
        check_date(32'h20240101);

        // Read transaction.
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        tick;
        if (o_wb_ack !== 1)
            $fatal(1, "FAIL: missing read ack");
        check_date(32'h20240101);

        @(negedge i_clk);
        i_wb_stb = 0;
        tick;
        if (o_wb_ack !== 0)
            $fatal(1, "FAIL: ack without strobe");

        repeat (10) tick;
        check_date(32'h20240101);

        $display("PASS: rtcdate reference testbench (%0d checks)",
                 checks);
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: rtcdate");
    end
endmodule
