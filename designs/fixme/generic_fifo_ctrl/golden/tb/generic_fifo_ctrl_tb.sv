`timescale 1ns/1ps
module generic_fifo_ctrl_tb;

    reg wclk = 0, rclk = 0;
    reg wrst_n = 1, rrst_n = 1;
    reg wen = 0, ren = 0;

    wire wfull, walmost_full, mem_wen;
    wire rempty, ralmost_empty, mem_ren;
    wire [3:0] mem_waddr, mem_raddr;

    integer wp = 0, rp = 0;
    integer occupancy = 0;
    integer checks = 0;
    integer i, round;

    generic_fifo_ctrl dut (.*);

    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    task settle;
        begin
            repeat (6) @(posedge wclk);
            repeat (6) @(posedge rclk);
            #2;
        end
    endtask

    task check_status;
        begin
            settle;

            if (mem_waddr !== wp[3:0])
                $fatal(1,
                    "FAIL: write pointer expected=%h actual=%h",
                    wp[3:0], mem_waddr);

            if (mem_raddr !== rp[3:0])
                $fatal(1,
                    "FAIL: read pointer expected=%h actual=%h",
                    rp[3:0], mem_raddr);

            if (wfull !== (occupancy == 8))
                $fatal(1, "FAIL: full occupancy=%0d", occupancy);

            if (walmost_full !== (occupancy >= 2))
                $fatal(1,
                    "FAIL: almost full occupancy=%0d", occupancy);

            if (rempty !== (occupancy == 0))
                $fatal(1, "FAIL: empty occupancy=%0d", occupancy);

            if (ralmost_empty !== (occupancy <= 1))
                $fatal(1,
                    "FAIL: almost empty occupancy=%0d", occupancy);

            if ({mem_wen,mem_ren} !== 2'b00)
                $fatal(1, "FAIL: idle memory enables");

            checks = checks + 1;
        end
    endtask

    task reset_fifo;
        begin
            wen = 0;
            ren = 0;
            wrst_n = 0;
            rrst_n = 0;

            settle;

            @(negedge wclk);
            wrst_n = 1;

            @(negedge rclk);
            rrst_n = 1;

            wp = 0;
            rp = 0;
            occupancy = 0;

            check_status;
        end
    endtask

    task push;
        begin
            if (occupancy >= 8)
                $fatal(1, "Invalid test stimulus");

            @(negedge wclk);
            wen = 1;
            #1;

            if (mem_wen !== 1)
                $fatal(1, "FAIL: write enable");

            if (mem_waddr !== wp[3:0])
                $fatal(1, "FAIL: write address");

            @(posedge wclk);
            #1;

            wp = (wp + 1) % 16;
            occupancy = occupancy + 1;

            @(negedge wclk);
            wen = 0;

            check_status;
        end
    endtask

    task pop;
        begin
            if (occupancy <= 0)
                $fatal(1, "Invalid test stimulus");

            @(negedge rclk);
            ren = 1;
            #1;

            if (mem_ren !== 1)
                $fatal(1, "FAIL: read enable");

            if (mem_raddr !== rp[3:0])
                $fatal(1, "FAIL: read address");

            @(posedge rclk);
            #1;

            rp = (rp + 1) % 16;
            occupancy = occupancy - 1;

            @(negedge rclk);
            ren = 0;

            check_status;
        end
    endtask

    initial begin
        #1;
        reset_fifo;

        // Fill and drain repeatedly, including pointer wraparound.
        for (round = 0; round < 4; round = round + 1) begin
            for (i = 0; i < 8; i = i + 1)
                push;

            // A full FIFO must block memory writes.
            @(negedge wclk);
            wen = 1;
            #1;

            if (mem_wen !== 0)
                $fatal(1, "FAIL: write enabled while full");

            repeat (3) @(posedge wclk);

            @(negedge wclk);
            wen = 0;

            check_status;

            for (i = 0; i < 8; i = i + 1)
                pop;

            // Empty read request must not advance the pointer.
            @(negedge rclk);
            ren = 1;

            repeat (3) @(posedge rclk);

            @(negedge rclk);
            ren = 0;

            check_status;
        end

        // Interleaved operations.
        push;
        push;
        pop;
        push;
        pop;
        pop;

        // Reset with outstanding entries.
        push;
        push;
        push;
        reset_fifo;

        push;
        pop;

        $display(
            "PASS: generic_fifo_ctrl reference testbench (%0d checks)",
            checks
        );

        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: generic_fifo_ctrl");
    end

endmodule
