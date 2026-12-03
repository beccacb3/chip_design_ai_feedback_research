`timescale 1ns/1ps

module bresenham_line_tb;

    reg clk_i = 0;
    always #5 clk_i = ~clk_i;

    reg rst_i = 0;
    reg signed [31:0] pixel0_x_i = 0;
    reg signed [31:0] pixel0_y_i = 0;
    reg signed [31:0] pixel1_x_i = 0;
    reg signed [31:0] pixel1_y_i = 0;
    reg draw_line_i = 0;
    reg read_pixel_i = 0;

    wire busy_o, x_major_o, valid_o;
    wire signed [15:0] major_o, minor_o;

    integer checks = 0;
    integer lines = 0;

    bresenham_line dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .pixel0_x_i(pixel0_x_i),
        .pixel0_y_i(pixel0_y_i),
        .pixel1_x_i(pixel1_x_i),
        .pixel1_y_i(pixel1_y_i),
        .draw_line_i(draw_line_i),
        .read_pixel_i(read_pixel_i),
        .busy_o(busy_o),
        .x_major_o(x_major_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .valid_o(valid_o)
    );

    task tick;
        begin
            @(posedge clk_i);
            #1;
        end
    endtask

    task check_reset;
        begin
            @(negedge clk_i);
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            #1;

            checks = checks + 1;

            if ({busy_o,valid_o,x_major_o} !== 3'b000 ||
                major_o !== 16'b0 ||
                minor_o !== 16'b0)
                $fatal(1, "FAIL: Bresenham reset");

            @(negedge clk_i);
            rst_i = 0;
            tick();
        end
    endtask

    task draw_and_check(
        input integer x0,
        input integer y0,
        input integer x1,
        input integer y1
    );

        integer ax, ay, bx, by;
        integer dx, dy, dm, dn;
        integer expected_major, expected_minor;
        integer major_step, minor_step;
        integer k, j;
        integer expected_x, expected_y;
        integer rounded_offset;
        reg expected_x_major;

        begin
            // Normalize endpoint ordering.
            if (x0 > x1) begin
                ax = x1; ay = y1;
                bx = x0; by = y0;
            end else begin
                ax = x0; ay = y0;
                bx = x1; by = y1;
            end

            dx = bx - ax;
            dy = by >= ay ? by-ay : ay-by;

            expected_x_major = dx > dy;

            if (expected_x_major) begin
                dm = dx;
                dn = dy;
                major_step = 1;
                minor_step = by >= ay ? 1 : -1;
            end else begin
                dm = dy;
                dn = dx;
                major_step = by >= ay ? 1 : -1;
                minor_step = 1;
            end

            @(negedge clk_i);
            pixel0_x_i = x0 * 65536;
            pixel0_y_i = y0 * 65536;
            pixel1_x_i = x1 * 65536;
            pixel1_y_i = y1 * 65536;

            draw_line_i = 1;
            read_pixel_i = 0;
            tick();

            if (busy_o !== 1'b1)
                $fatal(1, "FAIL: busy not asserted");

            @(negedge clk_i);
            draw_line_i = 0;

            repeat (2) tick();

            for (k = 0; k <= dm; k = k + 1) begin

                // Independent geometric rounding oracle.
                if (dm == 0)
                    rounded_offset = 0;
                else
                    rounded_offset =
                        (2*k*dn + dm)/(2*dm);

                if (expected_x_major) begin
                    expected_x = ax + k*major_step;
                    expected_y = ay +
                        rounded_offset*minor_step;
                    expected_major = expected_x;
                    expected_minor = expected_y;
                end else begin
                    expected_y = ay + k*major_step;
                    expected_x = ax +
                        rounded_offset*minor_step;
                    expected_major = expected_y;
                    expected_minor = expected_x;
                end

                checks = checks + 1;

                if (busy_o !== 1'b1 ||
                    x_major_o !== expected_x_major ||
                    valid_o !== 1'b1 ||
                    $signed(major_o) !== expected_major ||
                    $signed(minor_o) !== expected_minor)
                    $fatal(1,
                        "FAIL: line (%0d,%0d)-(%0d,%0d) pixel=%0d expected=(%0d,%0d) actual=(%0d,%0d)",
                        x0,y0,x1,y1,k,
                        expected_major,expected_minor,
                        $signed(major_o),$signed(minor_o));

                // Stall on selected pixels.
                if (k == 2 && dm > 3) begin
                    @(negedge clk_i);
                    read_pixel_i = 0;

                    repeat (3) begin
                        tick();
                        checks = checks + 1;

                        if ($signed(major_o) !== expected_major ||
                            $signed(minor_o) !== expected_minor ||
                            busy_o !== 1'b1 ||
                            valid_o !== 1'b0)
                            $fatal(1, "FAIL: stalled pixel changed");
                    end
                end

                @(negedge clk_i);
                read_pixel_i = 1;
                tick();
            end

            checks = checks + 1;

            if (busy_o !== 1'b0 || valid_o !== 1'b0)
                $fatal(1, "FAIL: line did not complete");

            @(negedge clk_i);
            read_pixel_i = 0;
            repeat (2) tick();

            lines = lines + 1;
        end
    endtask

    initial begin
        check_reset();

        draw_and_check(2,3,12,3);
        draw_and_check(12,3,2,3);
        draw_and_check(4,2,4,12);
        draw_and_check(4,12,4,2);

        draw_and_check(2,2,10,10);
        draw_and_check(2,10,10,2);

        draw_and_check(2,3,12,7);
        draw_and_check(2,9,12,5);

        draw_and_check(3,2,7,12);
        draw_and_check(3,12,7,2);

        draw_and_check(12,7,2,3);
        draw_and_check(7,2,3,12);

        draw_and_check(0,0,0,0);
        draw_and_check(7,7,7,7);

        draw_and_check(0,0,8,4);
        draw_and_check(0,8,8,4);

        // Exhaustive small positive-coordinate endpoints.
        for (integer x = 0; x < 7; x = x + 1)
            for (integer y = 0; y < 7; y = y + 1)
                draw_and_check(8,8,8+x,8+y);

        // Interrupt an active line with reset.
        @(negedge clk_i);
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 20 * 65536;
        pixel1_y_i = 10 * 65536;
        draw_line_i = 1;
        tick();

        check_reset();

        draw_and_check(1,1,6,3);

        $display(
            "PASS: bresenham_line reference testbench (%0d checks, %0d lines)",
            checks, lines
        );

        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: Bresenham reference");
    end

endmodule
