module tb_REQ_VERTICAL_SYNC_TIMING;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam VISIBLE_HEIGHT = 480;
    localparam FRONT_PORCH_END = 491;
    localparam SYNC_PULSE_END = 493;
    localparam BACK_PORCH_END = 524;

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #40 reset_n = 1; // Release reset after 2 clock cycles

        // Wait for a few frames to observe the behavior
        repeat (10) @(posedge clk_50);

        // Check vertical sync timing
        check_vertical_sync_timing();

        // End simulation
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

    // Task to check vertical sync timing
    task check_vertical_sync_timing;
        integer vc;
        integer frame_count;

        // Initialize counters
        vc = 0;
        frame_count = 0;

        // Simulate for enough time to cover multiple frames
        while (frame_count < 10) begin
            @(posedge clk_50);
            if (reset_n) begin
                // Check VGA_VS and vc behavior
                if (vc < VISIBLE_HEIGHT) begin
                    if (!VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during visible region (vc = %0d)", vc);
                    end
                end else if (vc >= FRONT_PORCH_END && vc < SYNC_PULSE_END) begin
                    if (VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse (vc = %0d)", vc);
                    end
                end else if (vc >= SYNC_PULSE_END && vc < BACK_PORCH_END) begin
                    if (VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during back porch (vc = %0d)", vc);
                    end
                end else if (vc >= BACK_PORCH_END) begin
                    if (VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low after back porch (vc = %0d)", vc);
                    end
                end

                // Increment vertical counter
                vc = (vc + 1) % 525; // Reset vc after reaching 524
                if (vc == 0) frame_count++; // Increment frame count on reset
            end
        end
    endtask

endmodule
