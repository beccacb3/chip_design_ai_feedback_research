`timescale 1ns/1ps

module async_fifo_tb;

    reg wr_clk = 0;
    reg rd_clk = 0;

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    reg wr_reset_n = 1;
    reg rd_reset_n = 1;
    reg wr_en = 0;
    reg rd_en = 0;
    reg [7:0] wr_data = 0;

    wire full, afull, empty, aempty;
    wire [7:0] rd_data;

    reg [7:0] scoreboard [0:255];

    integer head = 0;
    integer tail = 0;
    integer count = 0;
    integer checks = 0;
    integer i, round;

    async_fifo dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    task check_bit(
        input actual,
        input wanted,
        input string label
    );
        begin
            checks = checks + 1;
            if (actual !== wanted)
                $fatal(1,
                    "FAIL: %s expected=%b actual=%b",
                    label, wanted, actual);
        end
    endtask

    task check_data(
        input [7:0] actual,
        input [7:0] wanted
    );
        begin
            checks = checks + 1;
            if (actual !== wanted)
                $fatal(1,
                    "FAIL: FIFO ordering expected=%h actual=%h",
                    wanted, actual);
        end
    endtask

    task settle;
        begin
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);
            #2;
        end
    endtask

    task check_flags;
        begin
            settle();
            check_bit(full, count == 4, "full");
            check_bit(afull, count == 3, "almost full");
            check_bit(empty, count == 0, "empty");
            check_bit(aempty, count == 1, "almost empty");

            if (count > 0)
                check_data(rd_data, scoreboard[head]);
        end
    endtask

    task reset_fifo;
        begin
            wr_en = 0;
            rd_en = 0;

            #2;
            wr_reset_n = 0;
            rd_reset_n = 0;

            repeat (4) @(posedge wr_clk);
            repeat (4) @(posedge rd_clk);

            @(negedge wr_clk);
            wr_reset_n = 1;

            @(negedge rd_clk);
            rd_reset_n = 1;

            head = 0;
            tail = 0;
            count = 0;

            check_flags();
        end
    endtask

    task push(input [7:0] value);
        begin
            @(negedge wr_clk);

            if (count >= 4 || full !== 1'b0)
                $fatal(1, "TEST ERROR: illegal write");

            wr_data = value;
            wr_en = 1;

            @(posedge wr_clk);
            #2;

            scoreboard[tail] = value;
            tail = tail + 1;
            count = count + 1;

            @(negedge wr_clk);
            wr_en = 0;

            check_flags();
        end
    endtask

    task pop;
        begin
            @(negedge rd_clk);

            if (count <= 0 || empty !== 1'b0)
                $fatal(1, "TEST ERROR: illegal read");

            // Fast mode exposes the current head before
            // the read edge advances the pointer.
            check_data(rd_data, scoreboard[head]);

            rd_en = 1;

            @(posedge rd_clk);
            #2;

            head = head + 1;
            count = count - 1;

            @(negedge rd_clk);
            rd_en = 0;

            check_flags();
        end
    endtask

    initial begin
        reset_fifo();

        // Single entry and almost-empty behavior.
        push(8'h00);
        pop();

        push(8'hff);
        pop();

        // Fill and drain repeatedly, crossing pointer wrap.
        for (round = 0; round < 8; round = round + 1) begin
            for (i = 0; i < 4; i = i + 1)
                push(round * 29 + i * 7);

            check_flags();

            for (i = 0; i < 4; i = i + 1)
                pop();

            check_flags();
        end

        // Interleaved legal reads and writes.
        push(8'h12);
        push(8'h34);
        pop();

        push(8'h56);
        push(8'h78);
        pop();

        push(8'h9a);
        push(8'hbc);

        pop();
        pop();
        pop();
        pop();

        // Changing input data while write is disabled
        // must not alter queued data.
        push(8'ha5);
        push(8'h5a);

        @(negedge wr_clk);
        wr_data = 8'hff;
        repeat (5) @(posedge wr_clk);

        @(negedge wr_clk);
        wr_data = 8'h00;
        repeat (5) @(posedge wr_clk);

        check_flags();
        pop();
        pop();

        // Reset with unread data.
        push(8'h11);
        push(8'h22);
        push(8'h33);

        reset_fifo();

        // Verify operation after reset.
        push(8'hde);
        push(8'had);
        push(8'hbe);
        push(8'hef);

        pop();
        pop();
        pop();
        pop();

        check_flags();

        $display(
            "PASS: async_fifo reference testbench (%0d checks)",
            checks
        );
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: async FIFO reference");
    end

endmodule
