<%@ page import="java.sql.*, java.util.*" %>
<%
String leave_type = request.getParameter("leave_type");
String from = request.getParameter("from_date");
String to = request.getParameter("to_date");
String from_time = request.getParameter("from_time");
String to_time = request.getParameter("to_time");
String purpose = request.getParameter("purpose");

Connection con = null;
PreparedStatement ps = null;
ResultSet rs = null;

try {
    Class.forName("oracle.jdbc.driver.OracleDriver");
    con = DriverManager.getConnection(
        "jdbc:oracle:thin:@//localhost:1521/pdbclw",
        "clw",
        "clw123"
    );

    HttpSession hs = request.getSession();
    String global_control_no = (String)hs.getAttribute("global_control_no");
    String global_fwd_userid = (String)hs.getAttribute("global_fwd_userid");

    // 1️⃣ Check leave balance first
    String balCheckSQL = "SELECT balance FROM emp_leave_bal WHERE control_no=? AND leave_type=?";
    ps = con.prepareStatement(balCheckSQL);
    ps.setInt(1, Integer.parseInt(global_control_no));
    ps.setString(2, leave_type);
    rs = ps.executeQuery();

    if (!rs.next()) {
        out.println("<script>alert('Leave type not found for this employee.'); history.back();</script>");
        return;
    }

    double balance = rs.getDouble("balance");
    // Calculate leave days
    ps.close();
    rs.close();

    String daysSQL = "SELECT (TO_DATE(?, 'YYYY-MM-DD') - TO_DATE(?, 'YYYY-MM-DD')) + 1 AS days FROM dual";
    ps = con.prepareStatement(daysSQL);
    ps.setString(1, to);
    ps.setString(2, from);
    rs = ps.executeQuery();
    rs.next();
    double daysRequested = rs.getDouble("days");
    ps.close();
    rs.close();

    if (daysRequested > balance) {
        out.println("<script>alert('Insufficient Leave Balance.'); history.back();</script>");
        return;
    }

    // 2️⃣ Deduct balance
    String updateSQL = "UPDATE emp_leave_bal SET balance = balance - ? WHERE control_no=? AND leave_type=?";
    ps = con.prepareStatement(updateSQL);
    ps.setDouble(1, daysRequested);
    ps.setInt(2, Integer.parseInt(global_control_no));
    ps.setString(3, leave_type);
    ps.executeUpdate();
    ps.close();

    // 3️⃣ Insert into emp_leave_tran
    String insertSQL = "INSERT INTO emp_leave_tran(control_no, leave_type, leave_from_dt, leave_to_dt, leave_purpose, leave_stats, leave_from_time, leave_to_time, dealing_asst, dealing_asst_indate, leave_id, app_date) " +
                       "VALUES (?, ?, TO_DATE(?, 'YYYY-MM-DD'), TO_DATE(?, 'YYYY-MM-DD'), ?, 'N', ?, ?, ?, sysdate, (SELECT NVL(MAX(leave_id)+1, TO_CHAR(sysdate,'YYYYMM')||'00001') FROM emp_leave_tran WHERE TO_CHAR(app_date,'YYYYMM')=TO_CHAR(sysdate,'YYYYMM')), sysdate)";
    ps = con.prepareStatement(insertSQL);
    ps.setInt(1, Integer.parseInt(global_control_no));
    ps.setString(2, leave_type);
    ps.setString(3, from);
    ps.setString(4, to);
    ps.setString(5, purpose);
    ps.setString(6, from_time);
    ps.setString(7, to_time);
    ps.setString(8, global_fwd_userid);

    int result = ps.executeUpdate();

    if (result > 0) {
        out.println("<script>alert('Leave application submitted successfully.'); window.location='my_app.jsp';</script>");
    } else {
        out.println("<script>alert('Submission failed.'); history.back();</script>");
    }

} catch (Exception e) {
    out.println("<h3>Error: " + e.getMessage() + "</h3>");
    e.printStackTrace();
} finally {
    if (rs != null) rs.close();
    if (ps != null) ps.close();
    if (con != null) con.close();
}
%>